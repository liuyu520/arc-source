import CryptoKit
import Foundation

public enum ArcIdentity {
    public static func uuid(_ identifier: String) -> UUID {
        if let uuid = UUID(uuidString: identifier) { return uuid }
        var bytes = Array(SHA256.hash(data: Data(("ArcReplica.NativeID:" + identifier).utf8)).prefix(16))
        bytes[6] = (bytes[6] & 15) | 0x80
        bytes[8] = (bytes[8] & 63) | 0x80
        return bytes.withUnsafeBufferPointer {
            UUID(
                uuid: (
                    $0[0], $0[1], $0[2], $0[3], $0[4], $0[5], $0[6], $0[7], $0[8], $0[9], $0[10], $0[11],
                    $0[12], $0[13], $0[14], $0[15]
                ))
        }
    }
}

public struct BrowserSplitGroup: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var arcID: String
    public var spaceID: UUID
    public var profileID: UUID
    public var parentID: UUID?
    public var title: String?
    public var location: TabLocation
    public var sortIndex: Int
    public var tabIDs: [UUID]
    public var horizontal: Bool
    public var widthFactors: [Double]
    public var focusedTabID: UUID?
}

public struct ArcPreservedItem: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var arcID: String
    public var spaceID: UUID
    public var parentID: UUID?
    public var kind: String
    public var title: String
    public var sortIndex: Int
    public var location: TabLocation
    public var raw: JSONValue
}

public struct ArcImportMetadata: Codable, Equatable, Sendable {
    public var sourceDirectory: String
    public var importedAt: Date
    public var fingerprints: [String: String]
    public var rawDocuments: [String: JSONValue]
    public var rawPreferences: [String: JSONValue]
    public var sourceItemCount: Int
    public var sourceSpaceCount: Int
    public var warnings: [String]
    /// Private offline records. Optional so older sessions stay readable.
    public var offlineArchiveAt: Date?
    public var importedHistory: Int?
    public var importedLogins: Int?
    public var importedCookies: Int?
    public var importedIcons: Int?
    public var importedExtensions: Int?
    public var importedBoosts: Int?
    public var historySeededFingerprint: String?
    public var loginsImported: Bool?
    public var extensionsImported: Bool?
    /// Visible retry flag for `runOfflineImport`.
    public var offlineCopyPending: Bool?
    /// Stage names that were last skipped, so the settings page can show what still needs fixing.
    public var offlineSkipped: [String]?

    /// True once a takeover run actually brought something over. The archive timestamp alone is
    /// not enough: it is written even when every later stage skipped or threw. Every counted
    /// stage is included, so a Boost-only or icon-only takeover is not reported as empty.
    public var hasOfflineData: Bool {
        offlineArchiveAt != nil
            && [
                importedHistory, importedLogins, importedCookies, importedExtensions, importedIcons,
                importedBoosts,
            ]
            .contains { ($0 ?? 0) > 0 }
    }

    /// Splits `offlineSkipped` into the stages that still have a written gap and the plain notes
    /// (no live Arc, already expired cookie sets) that do not need another run.
    public var offlineGaps: [String] {
        (offlineSkipped ?? []).filter { $0.hasPrefix(ArcOfflineGap.prefix) }
    }

    public var offlineNotes: [String] {
        (offlineSkipped ?? []).filter { !$0.hasPrefix(ArcOfflineGap.prefix) }
    }
}

extension BrowserState {
    public var arcImportHasOfflineData: Bool { arcImport?.hasOfflineData == true }
}

public struct SidebarEntry: Identifiable, Equatable, Sendable {
    public enum Kind: Equatable, Sendable { case tab, folder, split, preserved }
    public var id: UUID
    public var kind: Kind
    public var sortIndex: Int
}

extension BrowserState {
    public func sidebarEntries(parentID: UUID? = nil, location: TabLocation = .pinned, spaceID: UUID? = nil)
        -> [SidebarEntry]
    {
        BrowserSidebarIndex(self).entries(
            in: spaceID ?? currentSpaceID, parentID: parentID, location: location)
    }
    public var activeSplitGroup: BrowserSplitGroup? { splitGroups?.first { $0.id == activeSplitGroupID } }
    public func preferredSpaceID(for profileID: UUID) -> UUID? {
        currentSpace.profileID == profileID ? currentSpaceID : spaces.first { $0.profileID == profileID }?.id
    }

    public func searchURL(_ input: String, profileID: UUID? = nil) -> URL? {
        let identifier = profileID ?? currentSpace.profileID
        // `arc://` pages are local, so they resolve even for a profile without a search template.
        switch InputResolver.parse(input) {
        case .navigation(let url):
            return ArcInternalScheme.isInternal(url) || profiles.contains { $0.id == identifier } ? url : nil
        case .search(let text):
            guard let profile = profiles.first(where: { $0.id == identifier }) else { return nil }
            if let match = matchingSiteSearch(input, profileID: identifier), !match.terms.isEmpty {
                return SearchTemplate.url(template: match.site.urlTemplate, terms: match.terms)
            }
            return SearchTemplate.url(template: profile.searchURLTemplate, terms: text)
        case nil: return nil
        }
    }

}

public enum ArcExternalDestination: Equatable, Sendable {
    case space(UUID)
    case littleArc
}
extension BrowserState {
    public var usesGlobalLittleArcShortcut: Bool {
        littleArcGlobalShortcut ?? arcImport?.rawPreferences["globalLittleBrowserHotkeyEnabled"]?.bool ?? true
    }

    public var usesLittleArcModifierClick: Bool {
        littleArcModifierClick ?? arcImport?.rawPreferences["optionCommandClickLittleArcEntryPointEnabled"]?.bool ?? true
    }

    public var opensExternalLinksInLittleArc: Bool {
        littleArcExternalLinks ?? arcImport?.rawPreferences["openExternalLinksInLittleBrowserEnabled"]?.bool
            ?? (arcImport?.rawDocuments["StorableLinkRouting.json"]?["defaultDestination"].object["littleArc"] != nil)
    }

    public var littleArcInterval: TabArchiveInterval {
        if let littleArcArchiveInterval { return littleArcArchiveInterval }
        let preferences = arcImport?.rawPreferences
        if preferences?["autoArchiveLittleArcWindowsEnabled"]?.bool == false { return .never }
        return preferences?["autoArchiveLittleArcTimeThreshold"]?.string
            .flatMap(TabArchiveInterval.init(rawValue:)) ?? .sixHours
    }

    public func externalDestination(_ url: URL) -> ArcExternalDestination? {
        let config = arcImport?.rawDocuments["StorableLinkRouting.json"] ?? .object([:])
        func destination(_ value: JSONValue) -> ArcExternalDestination? {
            if value.object.keys.contains("littleArc") { return .littleArc }
            if value.object.keys.contains("space") {
                let reference = value["space"]["_0"]
                let string = reference.string ?? reference["specific"]["_0"].string ?? reference["id"].string
                if let string, let space = spaces.first(where: { $0.arcID == string }) {
                    return .space(space.id)
                }
                return .space(currentSpaceID)
            }
            return nil
        }
        for rule in config["rules"].array {
            let components = rule["sourceComponents"].array
            let matches =
                !components.isEmpty
                && components.allSatisfy { component in
                    let match = component["componentType"]["urlMatch"]
                    guard let pattern = match["_1"].string else { return false }
                    let operation = match["_0"].object.keys.first ?? "contains"
                    switch operation {
                    case "contains": return url.absoluteString.localizedCaseInsensitiveContains(pattern)
                    case "equals", "is":
                        return url.absoluteString.caseInsensitiveCompare(pattern) == .orderedSame
                    case "startsWith": return url.absoluteString.lowercased().hasPrefix(pattern.lowercased())
                    case "endsWith": return url.absoluteString.lowercased().hasSuffix(pattern.lowercased())
                    default: return false
                    }
                }
            if matches { return destination(rule["destination"]) }
        }
        // Explicit Air Traffic Control rules win over the user's default for unmatched links.
        if opensExternalLinksInLittleArc { return .littleArc }
        if case .space(let id) = destination(config["defaultDestination"]) { return .space(id) }
        return nil
    }
}
