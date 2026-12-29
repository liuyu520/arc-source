import ArcReplicaCore
import SwiftUI

struct TabActivityDetails {
    let status: String
    let reason: String
    let rest: Date?
    let eviction: Date?

    init(_ status: String, _ reason: String, rest: Date? = nil, eviction: Date? = nil) {
        self.status = status
        self.reason = reason
        self.rest = rest
        self.eviction = eviction
    }
}

extension BrowserStore {
    func activityDetails(for tab: BrowserTab, now: Date) -> TabActivityDetails {
        guard let session = controllers[tab.id], !session.isDisposed else {
            if tab.suspended { return TabActivityDetails("已关闭", "—") }
            return TabActivityDetails(evictedTabIDs.contains(tab.id) ? "已回收" : "未加载", "—")
        }
        if let page = session as? WebController { return page.activityDetails(for: tab, now: now) }
        let reason = tab.isKeptActive ? "保持Active" : session.audioPlaying ? "媒体播放" : "—"
        return TabActivityDetails(contentAlreadyShows(tab.id) ? "活动" : "后台", reason)
    }
}

struct TabActivityView: View {
    @ObservedObject var store: BrowserStore
    let filter: String

    private struct Row: Identifiable {
        let tab: BrowserTab
        let details: TabActivityDetails
        var id: UUID { tab.id }
    }

    var body: some View {
        let tabs = store.state.tabs.filter { tab in
            filter.isEmpty || [tab.customTitle ?? tab.title, tab.url, store.readIndex.spaces[tab.spaceID]?.title ?? ""]
                .contains { $0.localizedCaseInsensitiveContains(filter) }
        }
        TimelineView(.periodic(from: .now, by: 5)) { tick in
            let rows = tabs.map { Row(tab: $0, details: store.activityDetails(for: $0, now: tick.date)) }
            Table(rows) {
                TableColumn("标签页") { row in
                    let tab = row.tab
                    VStack(alignment: .leading, spacing: 3) {
                        Text(tab.customTitle ?? tab.title).lineLimit(1)
                        Text([store.readIndex.spaces[tab.spaceID]?.title, tab.displayHost ?? tab.url]
                            .compactMap { $0 }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    .padding(.vertical, 4)
                    .help(tab.url)
                }
                TableColumn("状态与保留原因") { row in
                    let details = row.details
                    VStack(alignment: .leading, spacing: 3) {
                        Text(details.status)
                        Text(details.reason).font(.caption).foregroundStyle(.secondary)
                            .lineLimit(1).help(details.reason)
                    }
                }.width(160)
                TableColumn("最近访问") { row in
                    timestamp(row.tab.lastUsedAt)
                }.width(112)
                TableColumn("预计休眠") { row in
                    timestamp(row.details.rest)
                }.width(112)
                TableColumn("可回收时间") { row in
                    timestamp(row.details.eviction)
                }.width(112)
            }
            .accessibilityIdentifier("library.tab-activity")
        }
        .padding(.top, 12)
    }

    @ViewBuilder private func timestamp(_ date: Date?) -> some View {
        if let date {
            Text(date, format: .dateTime.month(.twoDigits).day(.twoDigits).hour().minute()).monospacedDigit()
        } else {
            Text("—").foregroundStyle(.secondary)
        }
    }
}
