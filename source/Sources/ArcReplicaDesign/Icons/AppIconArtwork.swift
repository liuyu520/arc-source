import AppKit

/// The original local artwork, extracted from the old build script into reusable vector data.
public struct AppIconArtwork {
    private struct Specification: Decodable {
        struct Stroke: Decodable {
            let width: Double
            let points: [[Double]]
        }
        let canvasSize: Double
        let bounds: [Double]
        let cornerRadius: Double
        let gradientStart: [Double]
        let gradientEnd: [Double]
        let gradientAngle: Double
        let strokeColor: [Double]
        let strokes: [Stroke]
    }

    private let specification: Specification

    public init() { specification = DesignResources.decode("AppIcon", subdirectory: "Icons") }

    private func draw(in context: CGContext, size: CGFloat) {
        let s = specification
        context.saveGState()
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        let scale = size / s.canvasSize
        context.scaleBy(x: scale, y: scale)
        let bounds = NSRect(x: s.bounds[0], y: s.bounds[1], width: s.bounds[2], height: s.bounds[3])
        let shape = NSBezierPath(roundedRect: bounds, xRadius: s.cornerRadius, yRadius: s.cornerRadius)
        func color(_ rgb: [Double]) -> NSColor {
            NSColor(red: rgb[0], green: rgb[1], blue: rgb[2], alpha: 1)
        }
        NSGradient(starting: color(s.gradientStart), ending: color(s.gradientEnd))!.draw(
            in: shape, angle: s.gradientAngle)
        color(s.strokeColor).setStroke()
        for stroke in s.strokes {
            let path = NSBezierPath()
            path.lineWidth = stroke.width
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            for (index, point) in stroke.points.enumerated() {
                let position = NSPoint(x: point[0], y: point[1])
                if index == 0 { path.move(to: position) } else { path.line(to: position) }
            }
            path.stroke()
        }
        NSGraphicsContext.restoreGraphicsState()
        context.restoreGState()
    }

    public func png(size: Int) throws -> Data {
        guard (1...4096).contains(size),
            let bitmap = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
            let context = NSGraphicsContext(bitmapImageRep: bitmap)?.cgContext
        else { throw CocoaError(.fileWriteUnknown) }
        draw(in: context, size: CGFloat(size))
        guard let data = bitmap.representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return data
    }

    public func writeIconset(to directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for size in [16, 32, 128, 256, 512] {
            try png(size: size).write(to: directory.appendingPathComponent("icon_\(size)x\(size).png"))
            try png(size: size * 2).write(to: directory.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
        }
    }

    public func writePDF(to url: URL) throws {
        var box = CGRect(x: 0, y: 0, width: specification.canvasSize, height: specification.canvasSize)
        guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        context.beginPDFPage(nil)
        draw(in: context, size: specification.canvasSize)
        context.endPDFPage()
        context.closePDF()
    }

    public var svg: String {
        let s = specification
        func rgb(_ values: [Double]) -> String {
            values.map { String(Int(($0 * 255).rounded())) }.joined(separator: ",")
        }
        let radians = s.gradientAngle * .pi / 180
        let x = cos(radians) * 50
        let y = sin(radians) * 50
        let strokeColor = rgb(s.strokeColor)
        let paths = s.strokes.map { stroke in
            let points = stroke.points.map { "\($0[0]),\($0[1])" }.joined(separator: " ")
            return
                "<polyline points=\"\(points)\" fill=\"none\" stroke=\"rgb(\(strokeColor))\" stroke-width=\"\(stroke.width)\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/>"
        }.joined(separator: "\n")
        return """
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 \(s.canvasSize) \(s.canvasSize)">
            <defs><linearGradient id="background" x1="\(50-x)%" y1="\(50-y)%" x2="\(50+x)%" y2="\(50+y)%"><stop stop-color="rgb(\(rgb(s.gradientStart)))"/><stop offset="1" stop-color="rgb(\(rgb(s.gradientEnd)))"/></linearGradient></defs>
            <g transform="translate(0 \(s.canvasSize)) scale(1 -1)">
            <rect x="\(s.bounds[0])" y="\(s.bounds[1])" width="\(s.bounds[2])" height="\(s.bounds[3])" rx="\(s.cornerRadius)" fill="url(#background)"/>
            \(paths)
            </g></svg>
            """
    }
}
