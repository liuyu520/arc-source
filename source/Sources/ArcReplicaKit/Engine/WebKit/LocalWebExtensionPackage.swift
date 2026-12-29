import Foundation

/// Copies an explicitly selected local package; the original is never used as a live extension.
enum LocalWebExtensionPackage {
    enum Kind: String, Codable, Sendable {
        case directory = "resources"
        case archive = "extension.zip"
    }

    enum ImportError: LocalizedError {
        case unsupportedSource, missingManifest, specialFile, invalidCRX

        var errorDescription: String? {
            switch self {
            case .unsupportedSource: "请选择含 manifest.json 的目录、manifest.json、ZIP 或 CRX 文件。"
            case .missingManifest: "扩展目录根部缺少 manifest.json。"
            case .specialFile: "扩展包不能包含符号链接或特殊文件。"
            case .invalidCRX: "CRX 文件损坏，或不是受支持的 CRX2 / CRX3 格式。"
            }
        }
    }

    static func copy(from selectedURL: URL, to destination: URL) throws -> Kind {
        let source =
            selectedURL.lastPathComponent == "manifest.json"
            ? selectedURL.deletingLastPathComponent() : selectedURL
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey]
        let values = try source.resourceValues(forKeys: keys)
        guard values.isSymbolicLink != true else { throw ImportError.specialFile }
        let files = FileManager.default
        if values.isDirectory == true {
            let manifest = source.appendingPathComponent("manifest.json")
            guard files.fileExists(atPath: manifest.path) else { throw ImportError.missingManifest }
            try checkDirectory(source, keys: keys)
            let resources = destination.appendingPathComponent(Kind.directory.rawValue, isDirectory: true)
            try files.copyItem(at: source, to: resources)
            try checkDirectory(resources, keys: keys)
            return .directory
        }
        guard values.isRegularFile == true else { throw ImportError.unsupportedSource }
        let archive = destination.appendingPathComponent(Kind.archive.rawValue)
        switch source.pathExtension.lowercased() {
        case "zip": try files.copyItem(at: source, to: archive)
        case "crx": try copyCRXPayload(from: source, to: archive)
        default: throw ImportError.unsupportedSource
        }
        return .archive
    }

    private static func checkDirectory(_ url: URL, keys: Set<URLResourceKey>) throws {
        var enumerationError: Error?
        let entries = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys)) {
            _, error in
            enumerationError = error
            return false
        }
        guard let entries else { throw ImportError.specialFile }
        for case let entry as URL in entries {
            let values = try entry.resourceValues(forKeys: keys)
            guard values.isSymbolicLink != true,
                values.isDirectory == true || values.isRegularFile == true
            else { throw ImportError.specialFile }
        }
        if let enumerationError { throw enumerationError }
    }

    // This is a local import, not Chrome Web Store signature verification. Only the ZIP
    // payload is passed to WebKit; the wrapper does not grant any publisher trust.
    private static func copyCRXPayload(from source: URL, to destination: URL) throws {
        let input = try FileHandle(forReadingFrom: source)
        defer { try? input.close() }
        let length = try input.seekToEnd()
        try input.seek(toOffset: 0)
        guard let header = try input.read(upToCount: 12), header.count == 12,
            header.prefix(4).elementsEqual([0x43, 0x72, 0x32, 0x34])
        else { throw ImportError.invalidCRX }
        let version = littleEndian(header, at: 4)
        let fieldLength = littleEndian(header, at: 8)
        let payloadOffset: UInt64
        switch version {
        case 2:
            guard let signatureLength = try input.read(upToCount: 4), signatureLength.count == 4
            else { throw ImportError.invalidCRX }
            payloadOffset = 16 + fieldLength + littleEndian(signatureLength, at: 0)
        case 3: payloadOffset = 12 + fieldLength
        default: throw ImportError.invalidCRX
        }
        guard length >= payloadOffset + 4 else { throw ImportError.invalidCRX }
        try input.seek(toOffset: payloadOffset)
        guard let magic = try input.read(upToCount: 4),
            magic.elementsEqual([0x50, 0x4b, 0x03, 0x04])
        else { throw ImportError.invalidCRX }
        try input.seek(toOffset: payloadOffset)
        _ = FileManager.default.createFile(atPath: destination.path, contents: nil)
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }
        while let block = try input.read(upToCount: 1_048_576), !block.isEmpty {
            try output.write(contentsOf: block)
        }
        try output.synchronize()
    }

    private static func littleEndian(_ bytes: Data, at offset: Int) -> UInt64 {
        (0..<4).reduce(0) { $0 | (UInt64(bytes[offset + $1]) << ($1 * 8)) }
    }
}
