import ArcReplicaDesign
import Foundation

@main struct ArcAssetTool {
    static func main() throws {
        let arguments = CommandLine.arguments
        guard arguments.count == 2 else {
            fputs("Usage: ArcAssetTool <output-directory>\n", stderr)
            exit(2)
        }
        let output = URL(fileURLWithPath: arguments[1], isDirectory: true)
        let artwork = AppIconArtwork()
        try artwork.writeIconset(to: output.appendingPathComponent("ArcReplica.iconset"))
        try artwork.png(size: 1024).write(to: output.appendingPathComponent("AppIcon.png"))
        try artwork.writePDF(to: output.appendingPathComponent("AppIcon.pdf"))
        try artwork.svg.write(
            to: output.appendingPathComponent("AppIcon.svg"), atomically: true, encoding: .utf8)
        print(output.path)
    }
}
