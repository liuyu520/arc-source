import AppKit
import ArcReplicaDesign
import SwiftUI

/// Compares the visible title with native regular and bold renders at the window's backing scale.
/// The reference deliberately specifies the requested font independently of the row implementation.
@MainActor struct SidebarTitleComparison {
    static let selectedHex = "4C2E78"

    private struct Mask {
        let width: Int
        let height: Int
        let bits: [Bool]
        let whiteColumns: [Int]
        var white: Int { whiteColumns.reduce(0, +) }

        init?(_ image: CGImage, selected: Bool) {
            width = image.width
            height = image.height
            guard
                let context = CGContext(
                    data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { return nil }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
            var mask = [Bool]()
            var whiteCounts = [Int](repeating: 0, count: width)
            func brightness(_ pixel: UnsafeMutablePointer<UInt8>) -> Double {
                0.2126 * Double(pixel[0]) + 0.7152 * Double(pixel[1]) + 0.0722 * Double(pixel[2])
            }
            // The top of each column is clear of text, including on dark, saturated Space tints.
            let backdrop = (0..<width).map { brightness(data.advanced(by: $0 * 4)) }
            for i in 0..<(width * height) {
                let p = data.advanced(by: i * 4)
                let light = min(p[0], p[1], p[2])
                // A resting title is dark on the Space tint. Selected ink is light on purple.
                mask.append(selected ? light > 160 : brightness(p) < backdrop[i % width] * 0.72)
                if light >= 243 { whiteCounts[i % width] += 1 }
            }
            bits = mask
            whiteColumns = whiteCounts
        }

        /// Font rasterization can start one backing pixel either side of the reference baseline.
        func closest(to other: Mask, tolerance: Int) -> (error: Double, dx: Int, dy: Int) {
            var best = (error: 1.0, dx: 0, dy: 0)
            for dy in -tolerance...tolerance {
                for dx in -tolerance...tolerance {
                    var overlap = 0
                    var union = 0
                    for y in 0..<height {
                        for x in 0..<width {
                            let actual = bits[y * width + x]
                            let expected = other.at(x - dx, y - dy)
                            if actual || expected { union += 1 }
                            if actual && expected { overlap += 1 }
                        }
                    }
                    let error = 1 - Double(overlap) / Double(max(1, union))
                    if error < best.error { best = (error, dx, dy) }
                }
            }
            return best
        }

        /// Check white ink across the title, including the trailing ellipsis at narrow widths.
        func coversWhiteStrokes(of reference: Mask, dx: Int, glyphWidth: Int) -> Bool {
            guard reference.white > 0 else { return false }
            for start in stride(from: 0, to: reference.width, by: glyphWidth) {
                let end = min(start + glyphWidth, reference.width)
                let expected = reference.whiteColumns[start..<end].reduce(0, +)
                let left = max(0, min(width, start + dx))
                let right = max(left, min(width, end + dx))
                let actual = whiteColumns[left..<right].reduce(0, +)
                if expected >= 3 && Double(actual) < Double(expected) * 0.70 { return false }
            }
            return true
        }

        func at(_ x: Int, _ y: Int) -> Bool {
            x >= 0 && x < width && y >= 0 && y < height && bits[y * width + x]
        }
    }

    let passed: Bool
    let observed: String
    let actual: CGImage
    let expected: CGImage
    private let mask: Mask
    private let reference: Mask
    private let offset: (x: Int, y: Int)

    init?(title: String, selected: Bool, button: NSRect, in window: NSWindow) {
        // The button’s AX frame starts inside the row padding. The plain icon is 16 pt with a 10 pt gap.
        let leading: CGFloat = 26
        let screen = CGRect(
            x: button.minX + leading, y: button.midY - 10,
            width: floor(button.width - leading - 10), height: 20)
        guard screen.width >= 32, let actual = Self.capture(screen, in: window) else { return nil }
        let scale = CGFloat(actual.width) / screen.width
        let tint = NSBitmapImageRep(cgImage: actual).colorAt(x: 0, y: 0) ?? .white
        func render(_ weight: Font.Weight) -> CGImage? {
            let title = Text(verbatim: title).font(.system(size: TypeScale.body, weight: weight))
                .lineLimit(1).foregroundStyle(selected ? Color.white : Ink.secondary)
                .frame(width: screen.width, height: screen.height, alignment: .leading)
                .background(selected ? Color(hex: Self.selectedHex) : Color(nsColor: tint))
            let renderer = ImageRenderer(content: title)
            renderer.scale = scale
            return renderer.cgImage
        }
        guard let bold = render(.bold), let regular = render(.regular),
            let mask = Mask(actual, selected: selected),
            let boldMask = Mask(bold, selected: selected), let regularMask = Mask(regular, selected: selected)
        else { return nil }
        let tolerance = max(1, Int(ceil(scale)))
        let boldMatch = mask.closest(to: boldMask, tolerance: tolerance)
        let regularMatch = mask.closest(to: regularMask, tolerance: tolerance)
        let match = selected ? boldMatch : regularMatch
        let other = selected ? regularMatch : boldMatch
        reference = selected ? boldMask : regularMask
        passed =
            match.error < 0.28 && match.error + 0.04 < other.error
            && (!selected
                || mask.coversWhiteStrokes(
                    of: reference, dx: match.dx,
                    glyphWidth: max(1, Int(TypeScale.body * scale))))
        let shape = String(
            format: "粗体差异 %.1f%%，常规差异 %.1f%%，标题宽 %.0f pt",
            boldMatch.error * 100, regularMatch.error * 100, screen.width)
        observed = selected ? shape + "，白色像素 \(mask.white)（参考 \(reference.white)）" : shape
        self.mask = mask
        self.actual = actual
        expected = selected ? bold : regular
        offset = (match.dx, match.dy)
    }

    static func capture(_ screen: NSRect, in window: NSWindow) -> CGImage? {
        guard let view = window.contentView else { return nil }
        let rect = view.convert(window.convertFromScreen(screen), from: nil)
        guard !rect.isEmpty, let rep = view.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
        view.cacheDisplay(in: rect, to: rep)
        return rep.cgImage
    }

    static func hasWhiteStrokes(in image: CGImage) -> Bool {
        guard let mask = Mask(image, selected: true) else { return false }
        let area = mask.bits.count
        return mask.white > area / 50 && mask.bits.filter { $0 }.count < area / 2
    }

    /// Keep the comparison readable at a glance without resampling the underlying pixels.
    func sheet(title: String, difference: CGImage) -> CGImage? {
        func panel(_ label: String, _ image: CGImage) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: label).font(.system(size: 13, weight: .medium))
                Image(decorative: image, scale: 1).resizable().interpolation(.none)
                    .frame(width: CGFloat(image.width * 2), height: CGFloat(image.height * 2))
            }
        }
        let content = VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: title).font(.headline)
            panel("预期", expected)
            panel("实际", actual)
            panel("字形差异　红色为缺少的笔画，蓝色为多出的笔画", difference)
        }.padding(16).foregroundStyle(.black).background(.white)
        return ImageRenderer(content: content).cgImage
    }

    /// Red marks missing reference strokes; blue marks extra ink in the actual row.
    func difference() -> CGImage? {
        guard
            let context = CGContext(
                data: nil, width: mask.width, height: mask.height, bitsPerComponent: 8,
                bytesPerRow: mask.width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue),
            let data = context.data?.assumingMemoryBound(to: UInt8.self)
        else { return nil }
        for y in 0..<mask.height {
            for x in 0..<mask.width {
                let actual = mask.at(x, y)
                let expected = reference.at(x - offset.x, y - offset.y)
                let p = data.advanced(by: (y * mask.width + x) * 4)
                p[0] = actual == expected ? (actual ? 70 : 249) : (expected ? 210 : 28)
                p[1] = actual == expected ? p[0] : 60
                p[2] = actual == expected ? p[0] : (expected ? 60 : 230)
            }
        }
        return context.makeImage()
    }
}
