import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct LittleNewTabButton: View {
    let store: BrowserStore
    let session: LittleWindowSession
    var body: some View {
        Button(action: session.newTab) {
            Image(symbol: .add).font(.system(size: 13, weight: .medium))
                .frame(width: 24, height: 26).contentShape(Rectangle())
        }.buttonStyle(.plain).foregroundStyle(Ink.secondary)
            .help(store.commandHelp(.newTab)).accessibilityLabel("新建 Little Arc 标签页")
            .accessibilityIdentifier("little-arc-new-tab")
    }
}

struct LittleTabStrip: View {
    let store: BrowserStore
    @ObservedObject var session: LittleWindowSession

    var body: some View {
        GeometryReader { geometry in
            let count = CGFloat(max(1, session.tabs.count))
            let available = geometry.size.width - 30 // The add button remains outside the scroll view.
            let ideal = ((available + 4) / count).rounded(.down) - 4
            HStack(spacing: 6) {
                ScrollViewReader { reader in
                    ScrollView(.horizontal) {
                        HStack(spacing: 4) {
                            ForEach(session.tabs) { tab in
                                LittleTabButton(
                                    store: store, tab: tab, controller: tab.controller, active: tab === session.selected,
                                    select: { session.select(tab) }, close: { session.close(tab) })
                                    .frame(width: min(240, max(136, ideal))).id(tab.id)
                            }
                        }.padding(.vertical, 2)
                    }
                    .scrollIndicators(.hidden)
                    .onChange(of: session.selected.id, initial: true) { _, id in reader.scrollTo(id) }
                    .onChange(of: geometry.size.width) { _, _ in reader.scrollTo(session.selected.id) }
                }
                if ideal < 136 {
                    Menu {
                        ForEach(session.tabs) { tab in
                            Button {
                                session.select(tab)
                            } label: {
                                if tab === session.selected {
                                    Label(tab.title, systemImage: BrowserSymbol.checkmark.rawValue)
                                } else {
                                    Text(tab.title)
                                }
                            }
                        }
                    } label: {
                        Image(symbol: .down).frame(width: 20, height: 26)
                    }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                        .help("显示所有标签页").accessibilityLabel("显示所有标签页")
                }
                LittleNewTabButton(store: store, session: session)
            }
        }
        .frame(height: 32).padding(.horizontal, 10).padding(.bottom, 6)
        .accessibilityIdentifier("little-arc-tabs")
    }
}

private struct LittleTabButton: View {
    let store: BrowserStore
    let tab: LittleTab
    @ObservedObject var controller: BrowserSession
    let active: Bool
    let select: () -> Void
    let close: () -> Void

    var body: some View {
        SidebarHoverReader { hovering in
            HStack(spacing: 2) {
                Button(action: select) {
                    HStack(spacing: 7) {
                        if controller.loading {
                            ProgressView().controlSize(.small).frame(width: 16, height: 16)
                        } else if let page = tab.archiveTab {
                            TabGlyph(store: store, tab: page, siteIconOnly: true)
                        } else {
                            Image(symbol: .globe).frame(width: 16)
                        }
                        Text(tab.title).font(.system(size: 12, weight: active ? .semibold : .regular))
                            .lineLimit(1).truncationMode(.tail)
                        Spacer(minLength: 0)
                        if controller.audioPlaying { Image(symbol: .playing).font(.caption) }
                    }.padding(.leading, 9).frame(height: 28).contentShape(Rectangle())
                }
                .help([tab.title, (controller.url ?? tab.initialURL)?.absoluteString].compactMap { $0 }.joined(separator: "\n"))
                .accessibilityAddTraits(active ? .isSelected : [])
                .accessibilityIdentifier("little-arc-tab-\(tab.id)")
                Button(action: close) {
                    Image(symbol: .close).font(.system(size: 10, weight: .semibold))
                        .frame(width: 22, height: 24).contentShape(Rectangle())
                }.padding(.trailing, 3).foregroundStyle(active || hovering ? Ink.secondary : Ink.quaternary)
                    .help("关闭标签页").accessibilityLabel("关闭 \(tab.title)")
                    .accessibilityIdentifier("little-arc-tab-close-\(tab.id)")
            }
            .buttonStyle(.plain)
            .foregroundStyle(active ? Ink.primary : Ink.secondary)
            .background(active ? Surface.selected : (hovering ? Surface.hover : Fill.subtle),
                        in: RoundedRectangle(cornerRadius: Radius.sm, style: .continuous))
            .shadow(active ? .row : nil)
        }
    }
}
