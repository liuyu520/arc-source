import AppKit
import ArcCheckSupport
import ArcReplicaDesign
import Foundation

let recorder = CheckRecorder()
func check(_ name: String, _ condition: @autoclosure () -> Bool) {
    recorder.record(name, passed: condition())
}

do {
    let identity = AppIdentity.current
    let file = DesignResources.bundleURL.appendingPathComponent("Resources/AppIdentity.json")
    let metadata = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: String]
    check("Display name uses bundled metadata", identity.displayName == metadata?["displayName"])
    check("Version uses bundled metadata", identity.version == metadata?["version"])
    check("Bundle identifier is present", !identity.bundleIdentifier.isEmpty)
    check(
        "Executable name is a filename",
        !identity.executableName.isEmpty && !identity.executableName.contains("/"))

    for symbol in BrowserSymbol.allCases {
        check(
            "Control symbol: \(symbol.rawValue)",
            NSImage(systemSymbolName: symbol.rawValue, accessibilityDescription: nil) != nil)
    }
    for (native, symbol) in NativeSymbolCatalog.aliases.sorted(by: { $0.key < $1.key }) {
        check(
            "Imported alias exists: \(native)",
            NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil)
        check("Imported alias resolves: \(native)", NativeSymbolCatalog.resolve(native) == symbol)
    }
    check(
        "Unknown imported symbol preserves valid fallback",
        NativeSymbolCatalog.resolve("unknown.arc.symbol", fallback: "folder") == "folder")
    check(
        "Unknown fallback resolves to globe",
        NativeSymbolCatalog.resolve("unknown.arc.symbol", fallback: "also.unknown") == "globe")
    check("Valid symbol is unchanged", NativeSymbolCatalog.resolve("star") == "star")

    let artwork = AppIconArtwork()
    for size in [16, 32, 1024] {
        if let bitmap = NSBitmapImageRep(data: try artwork.png(size: size)) {
            check("PNG dimensions: \(size)", bitmap.pixelsWide == size && bitmap.pixelsHigh == size)
            check("PNG alpha channel: \(size)", bitmap.hasAlpha)
            check(
                "PNG corner transparency: \(size)", (bitmap.colorAt(x: 0, y: 0)?.alphaComponent ?? 1) < 0.01)
            check(
                "PNG artwork is visible: \(size)",
                (bitmap.colorAt(x: size / 2, y: size / 2)?.alphaComponent ?? 0) > 0.99)
            if size == 1024 {
                // Mid-height is the same row if the bitmap is flipped. These x positions sit on
                // the gradient, beside and inside the letter, not on its stroke.
                for point in [(160, 512), (512, 512), (864, 512)] {
                    let color = bitmap.colorAt(x: point.0, y: point.1)?.usingColorSpace(.deviceRGB)
                    let green = color?.greenComponent ?? 0
                    check(
                        "PNG background is a bright deep green: \(point.0),\(point.1)",
                        green > 0.70
                            && green > (color?.redComponent ?? 1) + 0.30
                            && green > (color?.blueComponent ?? 1) + 0.30
                            && (color?.alphaComponent ?? 0) > 0.99)
                }
                // The legs of the A cross this same row. The stroke is wide enough that the
                // centerline pixel is the letter color, not a blend with the background.
                for point in [(397, 512), (625, 512)] {
                    let color = bitmap.colorAt(x: point.0, y: point.1)?.usingColorSpace(.deviceRGB)
                    let red = color?.redComponent ?? 0
                    check(
                        "PNG letter is red: \(point.0),\(point.1)",
                        red > 0.80
                            && red > (color?.greenComponent ?? 1) + 0.40
                            && red > (color?.blueComponent ?? 1) + 0.40
                            && (color?.alphaComponent ?? 0) > 0.99)
                }
            }
        } else {
            check("PNG can be decoded: \(size)", false)
        }
    }
    for size in [0, 4097] {
        var rejected = false
        do { _ = try artwork.png(size: size) } catch { rejected = true }
        check("Invalid PNG size rejected: \(size)", rejected)
    }
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    try artwork.writeIconset(to: directory)
    for size in [16, 32, 128, 256, 512] {
        for (suffix, scale) in [("", 1), ("@2x", 2)] {
            let name = "icon_\(size)x\(size)\(suffix).png"
            let image = NSBitmapImageRep(data: try Data(contentsOf: directory.appendingPathComponent(name)))
            check(
                "Iconset member dimensions: \(name)",
                image?.pixelsWide == size * scale && image?.pixelsHigh == size * scale)
        }
    }
    check("SVG is valid XML", XMLParser(data: Data(artwork.svg.utf8)).parse())
    check("SVG letter is not white", !artwork.svg.contains("stroke=\"white\""))
    check("SVG letter stroke is red", artwork.svg.contains("stroke=\"rgb(230,38,43)\""))
    let pdf = directory.appendingPathComponent("AppIcon.pdf")
    try artwork.writePDF(to: pdf)
    let document = CGPDFDocument(pdf as CFURL)
    check("PDF has one page", document?.numberOfPages == 1)
    check(
        "PDF has vector canvas size",
        document?.page(at: 1)?.getBoxRect(.mediaBox).size == CGSize(width: 1024, height: 1024))
} catch {
    check("Design resource check failed: \(error.localizedDescription)", false)
}
print(String(decoding: try recorder.jsonData(), as: UTF8.self))
exit(recorder.failed == 0 ? 0 : 1)
