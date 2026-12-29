import Foundation

/// Stable accessibility identifiers for checks. Visible labels stay localized.
enum InterfaceID {
    static let sidebarScroll = "sidebar.scroll"
    static let sidebarResize = "sidebar.resize"
    static let sidebarIconColorWell = "sidebar.icon.colorWell"
    static let sidebarIconInput = "sidebar.icon.input"
    static func sidebarIconSwatch(_ hex: String) -> String { "sidebar.icon.swatch.\(hex)" }
    static let toolsInput = "tools.input"
    static let toolsMode = "tools.mode"
    static let toolsCopy = "tools.copy"
    static let toolsResult = "tools.result"
    static let pageMenu = "toolbar.pageMenu"
    static let retryPage = "page.retry"
    static let settingsSearch = "settings.search"
    static let settingsForm = "settings.form"
    /// The「已… · 撤销」bar over the bottom of the settings form.
    static let settingsUndo = "settings.undo"
    /// The「标记与文件夹」switches.
    static let settingsTaggedLaunchLoad = "settings.taggedLaunchLoad"
    static let settingsTaggedHoverSwitch = "settings.taggedHoverSwitch"
    static let settingsNewFolderCollapsed = "settings.newFolderCollapsed"
    /// The「复用原版 Arc 的浏览器 Cookie」switch in the 离线数据 section.
    static let settingsReuseArcCookies = "settings.reuseArcCookies"
    /// The「从原 Arc 补齐…」button under it.
    static let settingsOfflineImport = "settings.offlineImport"
    /// The host field of a link-routing rule.
    static let routingRuleHost = "routing-rule-host"
    static let littleArcGlobal = "little-arc-global-shortcut"
    static let littleArcClick = "little-arc-modifier-click"
    static let littleArcExternal = "little-arc-external-links"
    static let littleArcArchive = "little-arc-archive-interval"
    static let littleArcPromote = "little-arc-open-in-space"
    static let littleArcAddress = "little-arc-address"

    /// One chapter in the settings outline. `category` is the `SettingsCategory` raw value.
    static func settingsCategory(_ category: SettingsCategory) -> String {
        "settings.category.\(category.rawValue)"
    }

    /// The heading row a chapter opens with. The outline must scroll this row into view.
    static func settingsHeading(_ category: SettingsCategory) -> String {
        "settings.heading.\(category.rawValue)"
    }

    /// One row in the toolbar history menu. `place` is `back`, `current` or `forward`.
    /// `steps` is the distance from the current document; the current row uses 0.
    static func pageHistory(place: String, steps: Int) -> String {
        "page-history.\(place).\(steps)"
    }

    static func command(_ id: BrowserCommandID) -> String { "command.\(id.rawValue)" }
    static func sidebarTab(_ id: UUID) -> String { "sidebar.tab.\(id.uuidString)" }
    static func sidebarTag(_ id: UUID) -> String { "sidebar.tag.\(id.uuidString)" }
    /// 「已标记 N」 beside the PINNED and TODAY headings.
    static let sidebarTagFilter = "sidebar.filter.tagged"
    /// The list's one selected well, which travels from row to row.
    static let sidebarSelectionBlock = "sidebar.selection"
    static func splitDivider(_ group: UUID, index: Int) -> String {
        "split.divider.\(group.uuidString).\(index)"
    }
}
