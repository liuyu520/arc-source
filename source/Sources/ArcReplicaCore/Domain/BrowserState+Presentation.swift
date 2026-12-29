import Foundation

/// One ordering for the activity clock and eviction. Foreground panes still have
/// positions in the cache order but do not consume unattended ranks.
public struct PageVisitIndex {
    let orderedIDs: [UUID]
    private let ranks: [UUID: Int]

    public init(tabs: [BrowserTab], foreground: Set<UUID>, cluster: TimeInterval = 20) {
        let ordered = tabs.map { (id: $0.id, lastUsedAt: $0.lastUsedAt) }.sorted {
            $0.lastUsedAt == $1.lastUsedAt ? $0.id < $1.id : $0.lastUsedAt > $1.lastUsedAt
        }
        orderedIDs = ordered.map(\.id)
        var ranks: [UUID: Int] = [:]
        ranks.reserveCapacity(ordered.count)
        var newest: Date?
        for tab in ordered where !foreground.contains(tab.id) {
            let rank = ranks.count
            if rank == 1, let newest, newest.timeIntervalSince(tab.lastUsedAt) <= cluster {
                ranks[tab.id] = 0
            } else {
                ranks[tab.id] = rank
            }
            if rank == 0 { newest = tab.lastUsedAt }
        }
        self.ranks = ranks
    }

    public func rank(of id: UUID) -> Int { ranks[id] ?? 0 }

    public func budget(for id: UUID, strain: SystemStrain, timing: PageActivityPolicy.Timing?) -> VisitBudget {
        PageActivityPolicy.budget(rank: rank(of: id), strain: strain, timing: timing ?? .standard)
    }
}

extension BrowserState {
    /// Every mounted pane is protected, including imported split groups with more than two tabs.
    public var presentedTabIDs: Set<UUID> {
        Set([selectedTab?.id, secondaryTab?.id].compactMap { $0 }).union(activeSplitGroup?.tabIDs ?? [])
    }

    /// 0 is the page most recently left. The one used with it a moment earlier shares 0.
    /// Everyone currently on screen is left out of the line.
    public func unattendedRank(of id: UUID, foreground: Set<UUID>, cluster: TimeInterval = 20) -> Int {
        PageVisitIndex(tabs: tabs, foreground: foreground, cluster: cluster).rank(of: id)
    }

    public func retainedTabIDs(
        among available: Set<UUID>, warmLimit: Int = 10, now: Date = Date(),
        strain: SystemStrain = .calm
    ) -> Set<UUID> {
        retainedTabIDs(
            from: tabs.filter { available.contains($0.id) }, warmLimit: warmLimit, now: now,
            strain: strain)
    }

    public func taggedPagesToLoad() -> [BrowserTab] {
        guard taggedPagesLoadOnLaunch else { return [] }
        return preloadOrder(tabs.filter(\.loadsWhenTagged))
    }

    public func pagesToPreload() -> [BrowserTab] {
        let active = preloadOrder(tabs.filter(\.isKeptActive))
        return active + taggedPagesToLoad().filter { !$0.isKeptActive }
    }

    /// Favorites belonging to the current profile load with the current Space.
    private func preloadOrder(_ pages: [BrowserTab]) -> [BrowserTab] {
        let space = currentSpace
        return pages.filter { $0.isVisible(in: space) } + pages.filter { !$0.isVisible(in: space) }
    }

    public func retainedTabIDs(
        from candidates: [BrowserTab], warmLimit: Int = 10, now: Date = Date(),
        strain: SystemStrain = .calm, visits: PageVisitIndex? = nil
    ) -> Set<UUID> {
        guard !candidates.isEmpty else { return [] }
        let presented = presentedTabIDs
        let visits = visits ?? PageVisitIndex(tabs: tabs, foreground: presented)
        var keep = Set<UUID>()
        var warm = Set<UUID>()
        for tab in candidates {
            if presented.contains(tab.id) || tab.isKeptActive || keepsResident(tab.url) {
                keep.insert(tab.id)
            } else if !tab.suspended {
                let budget = visits.budget(for: tab.id, strain: strain, timing: pageActivityTiming)
                if PageActivityPolicy.keepsDocument(lastUsedAt: tab.lastUsedAt, now: now, budget: budget) {
                    keep.insert(tab.id)
                } else {
                    warm.insert(tab.id)
                }
            }
        }
        if keep.count < warmLimit, !warm.isEmpty {
            keep.formUnion(visits.orderedIDs.lazy.filter { warm.contains($0) }.prefix(warmLimit - keep.count))
        }
        return keep
    }
}
