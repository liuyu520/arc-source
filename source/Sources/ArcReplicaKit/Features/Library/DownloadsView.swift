import AppKit
import ArcReplicaCore
import SwiftUI

struct DownloadsView: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var coordinator: DownloadCoordinator
    let filter: String

    init(store: BrowserStore, filter: String) {
        self.store = store
        self.coordinator = store.downloadCoordinator
        self.filter = filter
    }
    private var records: [DownloadRecord] {
        (store.state.downloadRecords ?? []).filter {
            $0.profileID == store.state.currentSpace.profileID
                && (filter.isEmpty
                    || ($0.filename + ($0.sourceURL ?? "")).localizedCaseInsensitiveContains(filter))
        }
    }
    private func status(_ record: DownloadRecord) -> String {
        switch record.status {
        case .running: return "正在下载"
        case .pausing: return "正在暂停"
        case .paused: return "已暂停"
        case .interrupted: return "已中断"
        case .failed: return "下载失败"
        case .completed: return "已完成"
        case .cancelled: return "已取消"
        }
    }
    var body: some View {
        List {
            if records.isEmpty { Text("此 Profile 的下载记录会保留在这里。").foregroundStyle(.secondary) }
            ForEach(records) { record in
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text(record.filename).fontWeight(.medium).lineLimit(1)
                        Spacer()
                        Text(status(record)).font(.caption).foregroundStyle(.secondary)
                        if record.status == .running {
                            Button("暂停") { coordinator.pause(record.id) }
                        } else if record.resumeData != nil {
                            Button("继续") { coordinator.resume(record.id) }
                        } else if [.interrupted, .failed, .cancelled].contains(record.status),
                            record.sourceURL != nil
                        {
                            Button("重新下载…") { coordinator.retry(record.id) }
                        }
                        if record.status == .completed, let destination = record.destination {
                            Button("在 Finder 中显示") {
                                NSWorkspace.shared.activateFileViewerSelecting([
                                    URL(fileURLWithPath: destination)
                                ])
                            }
                        }
                    }
                    if record.status == .running {
                        ProgressView(value: coordinator.fractions[record.id]).accessibilityLabel("下载进度")
                    }
                    if record.receivedBytes > 0 {
                        Text(
                            ByteCountFormatter.string(fromByteCount: record.receivedBytes, countStyle: .file)
                        ).font(.caption).foregroundStyle(.secondary)
                    }
                    if let error = record.error {
                        Text(error).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                    }
                }.padding(.vertical, 7)
            }
        }.listStyle(.inset).padding(.horizontal, 9)
    }
}
