import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

/// A window-wide row with a scrollable middle. The sidebar never owns its viewport.
struct SpaceBar: View {
    static let height: CGFloat = 40
    let store: BrowserStore
    let spaces: [Space]
    let selectedID: UUID

    init(store: BrowserStore) {
        self.store = store
        spaces = store.state.spaces
        selectedID = store.state.currentSpaceID
    }

    var body: some View {
        HStack(spacing: 0) {
            Button {
                store.perform(.library)
            } label: {
                FooterArtwork.library.resizable().scaledToFit().frame(width: 14, height: 17)
                    .frame(width: 32, height: 32).contentShape(Rectangle())
            }
            .help("归档与历史").accessibilityLabel("归档与历史")

            GeometryReader { viewport in
                ScrollViewReader { proxy in
                    ScrollView(.horizontal) {
                        HStack(spacing: 0) {
                            ForEach(spaces) { space in
                                SpaceIconButton(store: store, space: space, selected: space.id == selectedID)
                                    .id(space.id)
                            }
                        }
                        .frame(minWidth: viewport.size.width)
                        .onHover { store.setSpaceStripPointerInside($0) }
                    }
                    .scrollIndicators(.hidden)
                    .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                    .onChange(of: selectedID, initial: true) { _, id in
                        guard store.spaceStripShouldCenter() else { return }
                        proxy.scrollTo(id, anchor: .center)
                    }
                    .onChange(of: viewport.size.width) { _, _ in
                        guard store.spaceStripShouldCenterOnResize() else { return }
                        proxy.scrollTo(selectedID, anchor: .center)
                    }
                }
            }
            .frame(maxWidth: SpaceIconButton.width * CGFloat(max(4, spaces.count)))
            .frame(height: 32)

            Button {
                store.perform(.newSpace)
            } label: {
                Image(symbol: .add).font(.system(size: 16, weight: .semibold))
                    .frame(width: 32, height: 32).contentShape(Rectangle())
            }
            .help("新建 Space").accessibilityLabel("新建 Space")
        }
        .buttonStyle(.plain)
        .foregroundStyle(Ink.tertiary)
        .frame(height: Self.height)
        .padding(.horizontal, 10)
    }
}

private struct SpaceIconButton: View {
    static let width: CGFloat = 34
    let store: BrowserStore
    let space: Space
    let selected: Bool
    @State private var resting = false

    var body: some View {
        Button {
            store.switchSpace(space.id)
        } label: {
            icon
                .opacity(selected ? 1 : resting ? 0.78 : 0.5)
                .frame(width: Self.width, height: 32).contentShape(Rectangle())
        }
        .help(space.title).accessibilityLabel("切换到 \(space.title)")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .onHover { hovering in
            resting = hovering && !selected && store.pointerCanRestToActivate()
            store.scheduleSpaceHoverSwitch(space.id, hovering: hovering)
        }
        .contextMenu {
            Button(BrowserCommands.definition(.changeTabIcon).title) {
                store.iconPicker = SidebarIconRequest(
                    id: .space(space.id), title: space.title, current: space.arcIcon)
            }
            Button("重命名") {
                if let title = store.prompt(
                    title: "重命名 Space", label: "名称", initial: space.title)
                {
                    store.change {
                        if let i = $0.spaces.firstIndex(where: { $0.id == space.id }) {
                            $0.spaces[i].title = title
                        }
                    }
                }
            }
            if store.state.spaces.count > 1 {
                Button("删除 Space…") { confirmSpaceDeletion(space, using: store) }
            }
        }
    }

    @ViewBuilder private var icon: some View {
        if space.arcIcon?["icon"].string == "planet" {
            FooterArtwork.planet.resizable().scaledToFit().frame(width: 15, height: 12)
        } else if space.arcIcon == nil && space.icon == "square.stack" {
            Circle().frame(width: 8, height: 8)
        } else {
            NativeArcIcon(raw: space.arcIcon, fallback: space.icon, imageSize: 15)
                .font(.system(size: 14))
        }
    }
}

@MainActor
func confirmSpaceDeletion(_ space: Space, using store: BrowserStore) {
    let alert = NSAlert()
    alert.messageText = "删除「\(space.title)」？"
    alert.informativeText = "Today 标签将归档，固定标签和文件夹会删除。"
    alert.addButton(withTitle: "删除")
    alert.addButton(withTitle: "取消")
    if alert.runModal() == .alertFirstButtonReturn { store.change { $0.deleteSpace(space.id) } }
}

private enum FooterArtwork {
    static let library = image("SidebarLibrary", fallback: .archive)
    static let planet = image("SidebarPlanet", fallback: .globe)

    private static func image(_ name: String, fallback: BrowserSymbol) -> Image {
        let file = DesignResources.bundleURL.appendingPathComponent("Resources/Icons/\(name).svg")
        guard let icon = NSImage(contentsOf: file) else { return Image(symbol: fallback) }
        return Image(nsImage: icon).renderingMode(.template)
    }
}
