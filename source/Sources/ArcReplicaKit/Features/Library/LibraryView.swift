import AppKit
import ArcReplicaCore
import SwiftUI

struct LibraryView: View {
    @ObservedObject var store: BrowserStore
    @State var page: LibraryPage
    @State var filter = ""
    @State private var littleArcOnly = false
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("资料库").font(.system(size: 20, weight: .semibold, design: .rounded))
                Spacer()
                Picker("", selection: $page) {
                    Text("归档").tag(LibraryPage.archive)
                    Text("历史").tag(LibraryPage.history)
                    Text("下载").tag(LibraryPage.downloads)
                    Text("密码").tag(LibraryPage.passwords)
                    Text("笔记").tag(LibraryPage.notes)
                    Text("文件").tag(LibraryPage.files)
                    Text("画布").tag(LibraryPage.canvas)
                    Text("任务管理器").tag(LibraryPage.activity)
                    Text("设置").tag(LibraryPage.settings)
                }.pickerStyle(.segmented).frame(width: 560)
                Button("完成") { dismiss() }.keyboardShortcut(.defaultAction)
            }.padding(22)
            Divider()
            if page == .settings {
                SettingsView(store: store, passkeyAccess: store.passkeyAccess)
            } else {
                HStack {
                    TextField("搜索", text: $filter).textFieldStyle(.roundedBorder)
                    if page == .archive {
                        Toggle("仅 Little Arc", isOn: $littleArcOnly).toggleStyle(.button)
                    }
                }.padding(.horizontal, 22).padding(.top, 15)
                if page == .downloads {
                    DownloadsView(store: store, filter: filter)
                } else if page == .activity {
                    TabActivityView(store: store, filter: filter)
                } else if page == .history {
                    HistoryView(store: store, filter: filter)
                } else if page == .passwords {
                    PasswordsView(store: store, filter: filter)
                } else if page == .notes {
                    NotesLibraryView(store: store, filter: filter)
                } else if page == .files {
                    FilesLibraryView(store: store, filter: filter)
                } else if page == .canvas {
                    CanvasLibraryView(store: store, filter: filter)
                } else {
                    List {
                        switch page {
                        case .archive:
                            let entries = store.state.archive.filter {
                                (!littleArcOnly || $0.fromLittleArc == true)
                                    && (filter.isEmpty || ($0.tab.title + $0.tab.url).localizedCaseInsensitiveContains(filter))
                            }
                            if entries.isEmpty {
                                Text(filter.isEmpty && !littleArcOnly ? "关闭的 Today 标签和 Little Arc 会出现在这里。" : "没有匹配的归档。")
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(entries) { item in
                                HStack {
                                    TabGlyph(store: store, tab: item.tab, archived: true)
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(item.tab.title).fontWeight(.medium)
                                        Text(item.tab.url).font(.caption).foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    if item.fromLittleArc == true {
                                        Text("Little Arc").font(.caption).foregroundStyle(.secondary)
                                    }
                                    Text(item.archivedAt, style: .date).font(.caption).foregroundStyle(
                                        .secondary)
                                    Button("恢复") {
                                        store.change { $0.restore(item.id) }
                                        dismiss()
                                    }
                                }.padding(.vertical, 7)
                            }
                        case .history: EmptyView()
                        case .downloads: EmptyView()
                        case .passwords, .notes, .files, .canvas, .activity, .settings: EmptyView()
                        }
                    }.listStyle(.inset).padding(.horizontal, 9)
                }
            }
        }.background(Color(nsColor: .windowBackgroundColor))
    }
}
