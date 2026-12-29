import AppKit
import ArcReplicaDesign
import CoreImage
import SwiftUI

struct PageQRRequest: Identifiable, Equatable {
    let id = UUID()
    let url: String
    let title: String
}

enum PageQRCode {
    /// One QR symbol in byte mode at medium correction (version 40).
    static let maximumBytes = 2331

    static func image(for text: String, pointSize: CGFloat = 164) -> NSImage? {
        let data = Data(text.utf8)
        guard !data.isEmpty, data.count <= maximumBytes, let filter = CIFilter(name: "CIQRCodeGenerator")
        else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage, output.extent.width > 0 else { return nil }
        let scale = max(1, ceil((pointSize * 2) / output.extent.width))
        let scaled = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let rep = NSCIImageRep(ciImage: scaled)
        let image = NSImage(size: NSSize(width: pointSize, height: pointSize))
        image.addRepresentation(rep)
        return image
    }

    static func payload(in image: NSImage) -> String? {
        guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
            let ciImage = CIImage(bitmapImageRep: bitmap),
            let detector = CIDetector(
                ofType: CIDetectorTypeQRCode, context: nil,
                options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
        else { return nil }
        return (detector.features(in: ciImage) as? [CIQRCodeFeature])?.first?.messageString
    }
}

struct PageQRCard: View {
    let request: PageQRRequest
    let dismiss: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            if let image = PageQRCode.image(for: request.url) {
                PageQRImage(image: image).frame(width: 164, height: 164)
            } else {
                Text("无法生成二维码").font(.system(size: 12, weight: .medium))
            }
            Text(request.url).font(.system(size: TypeScale.body, weight: .medium)).foregroundStyle(
                Ink.secondary
            )
            .multilineTextAlignment(.center).lineLimit(3).textSelection(.enabled)
        }
        .padding(16)
        .frame(width: 208)
        .background(.white, in: RoundedRectangle(cornerRadius: Radius.xl, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.xl, style: .continuous).stroke(Line.hairline, lineWidth: 1)
        )
        .shadow(DropShadow.floating)
        .overlay(alignment: .topTrailing) {
            Button(action: dismiss) {
                Image(symbol: .close).font(.system(size: 9, weight: .bold)).padding(8)
                    .contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("关闭网址二维码")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("网址二维码面板")
    }
}

struct PageQRImage: NSViewRepresentable {
    let image: NSImage
    var label = BrowserCommands.definition(.pageQR).title

    func makeNSView(context: Context) -> NSImageView {
        let view = NSImageView()
        view.imageScaling = .scaleProportionallyUpOrDown
        view.imageAlignment = .alignCenter
        view.wantsLayer = true
        view.layer?.magnificationFilter = .nearest
        view.layer?.minificationFilter = .nearest
        view.setAccessibilityElement(true)
        view.setAccessibilityRole(.image)
        view.setAccessibilityLabel(label)
        view.image = image
        return view
    }

    func updateNSView(_ view: NSImageView, context: Context) {
        view.image = image
    }
}
