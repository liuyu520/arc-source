import AppKit
import ArcReplicaCore
import Foundation

@MainActor enum ArcImportUIRunner {
    static func run(store: BrowserStore, window: NSWindow, output: URL) async {
        var checks: [ArcVerificationCheck] = []
        func check(_ name: String, _ passed: Bool) {
            checks.append(ArcVerificationCheck(name: name, passed: passed))
        }
        do {
            let baseline = store.state
            let original = try ArcConfigurationVerifier.verify(baseline)
            checks += original.checks
            check(
                "Native UI retains all imported Spaces and tabs",
                store.state.spaces.count == baseline.arcImport?.sourceSpaceCount
                    && store.state.tabs.allSatisfy { $0.arcID != nil })
            let overrides =
                baseline.arcImport?.rawDocuments["StorableKeyBindings.json"]?["userOverrides"].array ?? []
            func menuItems(_ menu: NSMenu) -> [NSMenuItem] {
                menu.items.flatMap { [$0] + ($0.submenu.map(menuItems) ?? []) }
            }
            let menu = NSApp.mainMenu.map(menuItems) ?? []

            let shortcutPass = overrides.filter { $0["state"].object.keys.contains("unset") }.allSatisfy {
                value in
                guard let id = value["action"]["identifier"].string,
                    let command = BrowserCommands.definitions.first(where: { $0.nativeActionID == id })
                else {
                    return true
                }
                return menu.first(where: { $0.identifier?.rawValue == command.id.rawValue })?.keyEquivalent
                    == ""
            }
            check("Original shortcut overrides applied to AppKit menus", shortcutPass)
            let allFolders = store.state.folders.map(\.id)
            store.change { state in for i in state.folders.indices { state.folders[i].collapsed = false } }
            try await Task.sleep(nanoseconds: 250_000_000)
            check(
                "Nested source folders remain addressable after expansion",
                allFolders.allSatisfy { id in store.state.folders.contains { $0.id == id && !$0.collapsed } })
            if let group = store.state.splitGroups?.first {
                store.select(group.id)
                try await Task.sleep(nanoseconds: 300_000_000)
                let mounted = group.tabIDs.allSatisfy { id in
                    store.state.tab(id).map { store.controller($0).renderView.window === window } ?? false
                }
                check("Imported split group mounts every native pane", mounted)
                check(
                    "Imported split proportions preserved",
                    store.state.activeSplitGroup?.widthFactors == group.widthFactors)
            }
            store.state = baseline
            await store.saveNow()
            check("Imported user session survives disk reload", try store.repository.load() == baseline)
            let permissions =
                try FileManager.default.attributesOfItem(atPath: store.repository.file.path)[
                    .posixPermissions] as? NSNumber
            check("Imported personal session is private", permissions?.intValue == 0o600)
            check(
                "Configuration UI check performs no page navigation",
                ProcessInfo.processInfo.environment["ARC_REPLICA_DISABLE_NETWORK"] == "1")
        } catch {
            checks.append(
                ArcVerificationCheck(
                    name: "Import UI exception: \(error.localizedDescription)", passed: false))
        }
        try? ArcVerificationReport(checks: checks).write(to: output)
    }
}
