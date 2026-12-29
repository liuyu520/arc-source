import Foundation

extension BrowserState {
    public func validate() throws {
        func require(_ condition: Bool, _ reason: String) throws {
            if !condition { throw StateError.invalid(reason) }
        }
        try require(schemaVersion == 1, "不支持的存储版本 \(schemaVersion)")
        try require(!profiles.isEmpty && !spaces.isEmpty, "Profile 和 Space 不能为空")
        try require(
            profiles.allSatisfy { $0.historyLimitOverride.map { (1...50_000).contains($0) } ?? true },
            "历史记录保留上限无效")
        let profileIDs = Set(profiles.lazy.map(\.id))
        let spaceByID = spaces.indexedByID()
        let folderByID = folders.indexedByID()
        let tabPositions = Dictionary(tabs.indices.lazy.map { (tabs[$0].id, $0) }, uniquingKeysWith: { first, _ in first })
        let groupMembers = (splitGroups ?? []).indexedByID().mapValues { Set($0.tabIDs) }
        func visible(_ id: UUID, in spaceID: UUID) -> Bool {
            guard let i = tabPositions[id], let space = spaceByID[spaceID] else { return false }
            return tabs[i].isVisible(in: space)
        }
        try require(profileIDs.count == profiles.count, "Profile ID 重复")
        try require(spaceByID.count == spaces.count, "Space ID 重复")
        try require(tabPositions.count == tabs.count, "Tab ID 重复")
        try require(folderByID.count == folders.count, "Folder ID 重复")
        let downloads = downloadRecords ?? []
        try require(Set(downloads.map(\.id)).count == downloads.count, "下载 ID 重复")
        try require(
            downloads.allSatisfy { profileIDs.contains($0.profileID) && $0.receivedBytes >= 0 },
            "下载的 Profile 或进度无效")
        try require(groupMembers.count == (splitGroups ?? []).count, "分屏组 ID 重复")
        try require(spaceByID[currentSpaceID] != nil, "当前 Space 不存在")
        for space in spaces {
            try require(profileIDs.contains(space.profileID), "Space 的 Profile 不存在")
        }
        for folder in folders {
            try require(spaceByID[folder.spaceID] != nil, "Folder 的 Space 不存在")
        }
        for folder in folders {
            if let parent = folder.parentID {
                try require(
                    parent != folder.id
                        && folderByID[parent]?.spaceID == folder.spaceID,
                    "嵌套 Folder 的父节点无效")
            }
        }
        var visited = Set<UUID>()
        for folder in folders where !visited.contains(folder.id) {
            var trail = Set<UUID>()
            var current: UUID? = folder.id
            while let id = current, !visited.contains(id) {
                try require(trail.insert(id).inserted, "Folder 层级存在环")
                current = folderByID[id]?.parentID
            }
            visited.formUnion(trail)
        }
        for tab in tabs {
            try require(
                spaceByID[tab.spaceID]?.profileID == tab.profileID,
                "Tab 的 Profile/Space 不一致")
            if let folder = tab.folderID {
                try require(
                    folderByID[folder]?.spaceID == tab.spaceID
                        && tab.location == .pinned, "Tab 的 Folder 不一致")
            }
        }
        for (key, id) in selectedTabs {
            try require(
                UUID(uuidString: key).map { visible(id, in: $0) } ?? false,
                "选择的 Tab 不存在")
        }
        if let second = secondaryTabID {
            try require(
                visible(second, in: currentSpaceID) && selectedTabs[currentSpaceID.uuidString] != second, "分屏 Tab 不可见")
        }
        try require(
            profiles.allSatisfy {
                $0.archiveHoursOverride.map { $0.isFinite && $0 >= 0 } ?? true
            }, "归档间隔无效")
        for rule in routingRules { try require(spaceByID[rule.spaceID] != nil, "路由 Space 不存在") }
        for profile in profiles {
            guard let sites = profile.spaceCookieSites else { continue }
            try require(Set(sites.map(\.address)).count == sites.count && sites.allSatisfy {
                SpaceCookieSite($0.address, includesSubdomains: $0.includesSubdomains) == $0
            }, "按 Space 隔离的网站地址无效或重复")
        }
        let residents = residentWebsites ?? []
        try require(Set(residents.map(\.id)).count == residents.count, "常驻网站重复")
        try require(
            Set(residents.map { "\($0.scheme) \($0.host) \($0.prefix ?? "")" }).count == residents.count
                && residents.allSatisfy { site in
                    let parsed = ResidentWebsite.parsePrefix(site.fullAddress)
                    return parsed?.scheme == site.scheme && parsed?.host == site.host
                        && parsed?.prefix == site.prefix
                },
            "常驻网站地址无效")
        let styles = tabStyleRules ?? []
        try require(Set(styles.map(\.id)).count == styles.count, "标签样式的网址前缀重复")
        let cachedResources = staticResourceCacheRules ?? []
        try require(
            Set(cachedResources.map(\.id)).count == cachedResources.count
                && cachedResources.allSatisfy {
                    StaticResourceCacheRule(urlPrefix: $0.urlPrefix, maxAgeDays: $0.maxAgeDays) == $0
                },
            "静态资源缓存规则的网址前缀重复或无效")
        if let sync = cloudSync { try require(sync.revision >= 0, "云同步版本无效") }
        for group in splitGroups ?? [] {
            try require(group.tabIDs.count >= 2 && groupMembers[group.id]?.count == group.tabIDs.count, "分屏组成员无效")
            try require(
                group.tabIDs.allSatisfy { id in
                    tabPositions[id].map { tabs[$0].splitGroupID == group.id && tabs[$0].spaceID == group.spaceID } == true
                }, "分屏组引用不存在的标签")
        }
        for tab in tabs {
            if let group = tab.splitGroupID {
                try require(
                    groupMembers[group]?.contains(tab.id) == true,
                    "标签引用不存在的分屏成员关系")
            }
        }
        for profile in profiles {
            let searches = profile.siteSearches ?? []
            try require(searches.allSatisfy(\.isValid), "站点搜索无效")
            try require(Set(searches.map(\.keyword)).count == searches.count, "站点搜索关键词重复")
        }
        for rule in liveFolderRules ?? [] {
            try require(folderByID[rule.folderID] != nil, "实时文件夹不存在")
            try require(
                !rule.hostSuffix.isEmpty && !rule.hostSuffix.contains("/") && (1...20).contains(rule.limit),
                "实时文件夹规则无效")
        }
        for note in notes ?? [] {
            try require(profileIDs.contains(note.profileID), "笔记的 Profile 不存在")
            try require(!note.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "笔记标题为空")
        }
        let tray = trayFiles ?? []
        try require(Set(tray.map(\.id)).count == tray.count, "暂存项重复")
        try require(tray.allSatisfy(\.isSafeFilename), "暂存文件名无效")
        try require(
            tabs.allSatisfy { tab in
                tab.mediaVolume.map { $0.isFinite && (0...1).contains($0) } ?? true
            }, "标签音量无效")
        for canvas in canvases ?? [] {
            try require(profileIDs.contains(canvas.profileID), "画布的 Profile 不存在")
            try require(!canvas.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "画布标题为空")
            try require(canvas.strokes.count <= LocalCanvas.strokeLimit, "画布笔画过多")
            try require(
                canvas.strokes.allSatisfy { stroke in
                    stroke.xs.count == stroke.ys.count && stroke.xs.count <= CanvasStroke.pointLimit
                        && zip(stroke.xs, stroke.ys).allSatisfy { x, y in
                            x.isFinite && y.isFinite && (0...1).contains(x) && (0...1).contains(y)
                        }
                }, "画布笔画无效")
        }
    }
}
