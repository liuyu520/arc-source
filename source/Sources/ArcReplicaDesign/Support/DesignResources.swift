import Foundation

/// Resource lookup shared by SwiftPM consumers, the packaged app and the asset tool.
public enum DesignResources {
    private static let bundle: Bundle = {
        // SwiftPM's generated accessor searches beside the .app, then the build directory.
        // Prefer the app's Resources so a relocated signed bundle remains self-contained.
        if let url = Bundle.main.url(forResource: "ArcReplica_ArcReplicaDesign", withExtension: "bundle"),
            let packaged = Bundle(url: url)
        {
            return packaged
        }
        return Bundle.module
    }()

    public static var bundleURL: URL { bundle.bundleURL }

    static func decode<T: Decodable>(_ name: String, subdirectory: String? = nil) -> T {
        let directory = ["Resources", subdirectory].compactMap { $0 }.joined(separator: "/")
        guard let url = bundle.url(forResource: name, withExtension: "json", subdirectory: directory)
        else {
            preconditionFailure("Missing design resource: \(directory)/\(name).json")
        }
        do { return try JSONDecoder().decode(T.self, from: Data(contentsOf: url)) } catch {
            preconditionFailure("Invalid design resource \(name): \(error)")
        }
    }
}
