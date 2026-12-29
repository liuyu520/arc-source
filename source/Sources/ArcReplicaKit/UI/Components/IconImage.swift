import AppKit
import ArcReplicaCore
import ImageIO
import UniformTypeIdentifiers

enum IconImage {
    private static let pixelLimit = 128
    private static let pngKey = "customPNG"
    @MainActor private static let thumbnails: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 128
        return cache
    }()

    /// Store a thumbnail in the existing icon field so the session owns its pixels.
    static func importing(_ file: URL) async throws -> JSONValue {
        let scoped = file.startAccessingSecurityScopedResource()
        defer { if scoped { file.stopAccessingSecurityScopedResource() } }
        guard file.isFileURL, try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true,
            let data = try? Data(contentsOf: file)
        else { throw CocoaError(.fileReadCorruptFile) }
        return try await importing(data: data)
    }

    /// Same thumbnail path for bytes that came from the archived Arc icon caches.
    static func importing(data: Data) async throws -> JSONValue {
        let png = try await thumbnailPNG(data)
        return .object([pngKey: .string(png.base64EncodedString())])
    }

    static func thumbnailPNG(_ data: Data) async throws -> Data {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: pixelLimit,
        ]
        let image: CGImage?
        if let source = CGImageSourceCreateWithData(
            data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
            CGImageSourceGetCount(source) > 0,
            let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
            let pixels = bitmap(width: thumbnail.width, height: thumbnail.height)
        {
            pixels.draw(thumbnail, in: CGRect(x: 0, y: 0, width: pixels.width, height: pixels.height))
            image = pixels.makeImage()
        } else {
            // ImageIO does not thumbnail SVG. Draw its AppKit vector representation directly
            // into a bounded bitmap, including icons that only declare a viewBox.
            guard let rep = NSImage(data: data)?.representations.first,
                type(of: rep).imageUnfilteredTypes.contains(UTType.svg.identifier),
                rep.size.width.isFinite, rep.size.height.isFinite, min(rep.size.width, rep.size.height) > 0
            else { throw CocoaError(.fileReadCorruptFile) }
            let longest = max(rep.size.width, rep.size.height)
            let width = max(1, Int((rep.size.width / longest * CGFloat(pixelLimit)).rounded()))
            let height = max(1, Int((rep.size.height / longest * CGFloat(pixelLimit)).rounded()))
            guard let pixels = bitmap(width: width, height: height) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: pixels, flipped: false)
            let drawn = rep.draw(in: CGRect(x: 0, y: 0, width: width, height: height))
            NSGraphicsContext.restoreGraphicsState()
            image = drawn ? pixels.makeImage() : nil
        }
        let data = NSMutableData()
        guard let image,
            let destination = CGImageDestinationCreateWithData(
                data, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileReadCorruptFile) }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileReadCorruptFile) }
        return data as Data
    }

    private static func bitmap(width: Int, height: Int) -> CGContext? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    @MainActor static func custom(_ icon: JSONValue?) -> NSImage? {
        guard let text = icon?[pngKey].string, text.utf8.count <= 128 * 1024 else { return nil }
        let key = text as NSString
        if let cached = thumbnails.object(forKey: key) { return cached }
        guard let data = Data(base64Encoded: text), let image = decode(data, maximumPixelSize: pixelLimit)
        else { return nil }
        thumbnails.setObject(image, forKey: key)
        return image
    }

    static func decode(_ data: Data, maximumPixelSize: Int) -> NSImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int,
            (1...maximumPixelSize).contains(width), (1...maximumPixelSize).contains(height),
            let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return nil }
        return NSImage(cgImage: image, size: NSSize(width: width, height: height))
    }
}
