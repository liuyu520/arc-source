import Foundation

public enum ArcConfigurationMode: String, Codable, CaseIterable, Sendable {
    case independent
    case followArc
}

extension BrowserState {
    public var effectiveArcConfigurationMode: ArcConfigurationMode { arcConfigurationMode ?? .independent }
    public var isArcFollowEnabled: Bool {
        effectiveArcConfigurationMode == .followArc && arcFollow?.enabled == true
    }

    /// Local content outlives the imported sidebar. Keep a reachable owner and drop rules whose host moved away.
    mutating func retainLocalHosts(from local: BrowserState, indexed prior: BrowserStateIndex) {
        // Arc does not carry our per-tab preferences. Match both identity and profile.
        var archivedPreferences: [UUID: BrowserTab] = [:]
        for entry in local.archive where entry.tab.isTagged || entry.tab.keepActive == true {
            archivedPreferences[entry.tab.id] = entry.tab
        }
        func restorePreferences(_ tab: inout BrowserTab) {
            guard let previous = prior.tabs[tab.id] ?? archivedPreferences[tab.id],
                previous.profileID == tab.profileID else { return }
            tab.tagged = previous.tagged
            tab.keepActive = previous.keepActive
            if previous.keepActive == true { tab.suspended = previous.suspended }
        }
        for i in tabs.indices { restorePreferences(&tabs[i]) }
        for i in archive.indices { restorePreferences(&archive[i].tab) }

        var owners = Set(local.history.map(\.profileID))
        owners.formUnion((local.downloadRecords ?? []).map(\.profileID))
        owners.formUnion((local.notes ?? []).map(\.profileID))
        owners.formUnion((local.canvases ?? []).map(\.profileID))
        websiteAutomationPaused = local.websiteAutomationPaused
        // Original Arc has no Replica workflows. Both reimport and follow can replace a whole Profile.
        for i in profiles.indices {
            if let previous = prior.profiles[profiles[i].id] {
                profiles[i].websiteFillRules = previous.websiteFillRules
                profiles[i].websiteRuleVersions = previous.websiteRuleVersions
            }
        }
        for profile in local.profiles {
            let hasLocalSettings =
                profile.blocksAdsAndTrackers != nil || !(profile.siteSearches ?? []).isEmpty
                || profile.websiteFillRules?.isEmpty == false || profile.websiteRuleVersions?.isEmpty == false
                || profile.loginCookieSites != nil || profile.spaceCookieSites != nil
                || profile.historyLimitOverride != nil
                || (profile.arcProfilePath == nil
                    && (profile.searchURLTemplate != nil || profile.archiveHoursOverride != nil))
            guard owners.contains(profile.id) || hasLocalSettings else { continue }
            if !profiles.contains(where: { $0.id == profile.id }) { profiles.append(profile) }
            if !spaces.contains(where: { $0.profileID == profile.id }) {
                let space = local.spaces.first { candidate in
                    candidate.profileID == profile.id && !spaces.contains { $0.id == candidate.id }
                }
                spaces.append(space ?? Space(profileID: profile.id, title: profile.name))
            }
        }
        let hosts = BrowserStateIndex(self)
        liveFolderRules = local.liveFolderRules?.filter { rule in
            guard let folder = hosts.folders[rule.folderID], let old = prior.folders[rule.folderID] else {
                return false
            }
            return hosts.spaces[folder.spaceID]?.profileID == prior.spaces[old.spaceID]?.profileID
        }
        routingRules = local.routingRules.filter { rule in
            guard let space = hosts.spaces[rule.spaceID] else { return false }
            return space.profileID == prior.spaces[space.id]?.profileID
        }
    }
}

/// A missing policy in older sessions means an independent copy. Following is explicit opt-in.
public enum ArcConfigurationPolicy {
    public static func migrate(_ original: BrowserState) -> BrowserState {
        var state = original
        if state.arcConfigurationMode == nil { state.arcConfigurationMode = .independent }
        if state.effectiveArcConfigurationMode == .independent { state.arcFollow?.enabled = false }
        return state
    }

    public static func prepareImport(
        _ imported: BrowserState, mode: ArcConfigurationMode = .independent,
        preserving local: BrowserState? = nil
    )
        throws -> BrowserState
    {
        var state = imported
        if let local {
            state.history = local.history
            state.downloadRecords = local.downloadRecords
            state.boosts = local.boosts
            state.tabStyleRules = local.tabStyleRules
            state.staticResourceCacheRules = local.staticResourceCacheRules
            state.residentWebsites = local.residentWebsites
            state.pageActivityTiming = local.pageActivityTiming
            state.notes = local.notes
            state.canvases = local.canvases
            state.trayFiles = local.trayFiles
            state.replicaKeyBindings = local.replicaKeyBindings
            state.littleArcGlobalShortcut = local.littleArcGlobalShortcut
            state.littleArcModifierClick = local.littleArcModifierClick
            state.littleArcExternalLinks = local.littleArcExternalLinks
            state.littleArcArchiveInterval = local.littleArcArchiveInterval
            state.cloudSync = local.cloudSync
            let previous =
                local.arcImport == nil
                ? nil : (try? ArcConfigurationFollow.sourceState(local)).map(BrowserStateIndex.init)
            let localIndex = BrowserStateIndex(local)
            for profile in local.profiles {
                if let index = state.profiles.firstIndex(where: { $0.id == profile.id }) {
                    state.profiles[index].historyLimitOverride = profile.historyLimitOverride
                    state.profiles[index].loginCookieSites = profile.loginCookieSites
                    state.profiles[index].spaceCookieSites = profile.spaceCookieSites
                    state.profiles[index].blocksAdsAndTrackers = profile.blocksAdsAndTrackers
                    state.profiles[index].siteSearches = profile.siteSearches
                    let base = previous?.profiles[profile.id]
                    if base.map({ $0.searchURLTemplate != profile.searchURLTemplate })
                        ?? (profile.searchURLTemplate != nil)
                    {
                        state.profiles[index].searchURLTemplate = profile.searchURLTemplate
                    }
                    if base.map({ $0.archiveHoursOverride != profile.archiveHoursOverride })
                        ?? (profile.archiveHoursOverride != nil)
                    {
                        state.profiles[index].archiveHoursOverride = profile.archiveHoursOverride
                    }
                }
            }
            state.retainLocalHosts(from: local, indexed: localIndex)
            for index in state.tabs.indices {
                let tab = state.tabs[index]
                guard let prior = localIndex.tabs[tab.id], prior.profileID == tab.profileID else { continue }
                state.tabs[index].mediaVolume = prior.mediaVolume
                if previous?.tabs[tab.id].map({ $0.isMuted != prior.isMuted }) ?? (prior.muted != nil) {
                    state.tabs[index].muted = prior.muted
                }
            }
            for index in state.spaces.indices {
                let space = state.spaces[index]
                guard let prior = localIndex.spaces[space.id], prior.profileID == space.profileID,
                    let base = previous?.spaces[space.id], base.color != prior.color
                else { continue }
                state.spaces[index].color = prior.color
                state.spaces[index].arcTheme =
                    SpaceThemeColor.applying(hex: prior.color, to: space.arcTheme) ?? space.arcTheme
            }
        }
        state.arcConfigurationMode = mode
        if mode == .followArc {
            state.arcFollow = try ArcConfigurationFollow.start(imported, enabled: true)
        } else {
            state.arcFollow?.enabled = false
        }
        if let local, state != local { state.advanceCloudRevision(from: local) }
        return state
    }

    public static func select(_ mode: ArcConfigurationMode, in original: BrowserState) throws -> BrowserState
    {
        var state = original
        state.arcConfigurationMode = mode
        if mode == .followArc {
            if state.arcFollow == nil {
                state.arcFollow = try ArcConfigurationFollow.start(state, enabled: true)
            } else {
                state.arcFollow?.enabled = true
            }
        } else {
            state.arcFollow?.enabled = false
        }
        return state
    }
}
