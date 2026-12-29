import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct NativeArcIcon: View {
    let raw: JSONValue?
    let fallback: String
    var imageSize: CGFloat = 16
    /// Every branch stays inside `imageSize`. A long emoji or an unscaled symbol
    /// would otherwise paint outside a favorite card or a sidebar row.
    private func fitted<V: View>(_ content: V) -> some View {
        content.font(.system(size: imageSize)).frame(width: imageSize, height: imageSize).clipped()
    }

    /// A flat tile fills the same box as the other kinds. The square keeps the corner of a color
    /// swatch at the size it is drawn, and the circle matches a Space avatar.
    @ViewBuilder private func solid(_ color: Color, shape: String) -> some View {
        if shape == SolidIcon.circle {
            fitted(Circle().fill(color))
        } else {
            fitted(
                RoundedRectangle(cornerRadius: Radius.xs * imageSize / 16, style: .continuous).fill(color)
            )
        }
    }

    @ViewBuilder var body: some View {
        if let image = IconImage.custom(raw) {
            fitted(Image(nsImage: image).renderingMode(.original).resizable().interpolation(.high).scaledToFit())
        } else if let color = SolidIcon.color(in: raw) {
            solid(Color(hex: color), shape: SolidIcon.shape(in: raw))
        } else if let emoji = raw?["emoji_v2"].string ?? raw?["emoji"].string {
            fitted(Text(emoji).lineLimit(1).minimumScaleFactor(0.4))
        } else if let code = raw?["emoji"].double.flatMap(UInt32.init(exactly:)),
            let scalar = UnicodeScalar(code)
        {
            fitted(Text(String(scalar)).lineLimit(1).minimumScaleFactor(0.4))
        } else {
            let name = raw?["symbol"].string ?? raw?["icon"].string ?? fallback
            fitted(Image(resolvingSymbol: name, fallback: fallback))
        }
    }
}
