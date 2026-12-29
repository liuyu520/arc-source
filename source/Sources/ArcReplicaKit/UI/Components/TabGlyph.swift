import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

extension TabStyleRule {
    var backgroundColor: Color? { backgroundHex.map(Color.init(hex:)) }

    var foregroundColor: Color? {
        guard let backgroundHex, let rgb = SpaceThemeColor.rgb(hex: backgroundHex) else { return nil }
        // Choose the higher-contrast text color using relative sRGB luminance.
        func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(rgb.red) + 0.7152 * linear(rgb.green) + 0.0722 * linear(rgb.blue)
        return luminance > 0.179 ? .black : .white
    }

    @ViewBuilder func prefixIcon(size: CGFloat) -> some View {
        if let iconPrefix {
            NativeArcIcon(raw: iconPrefix, fallback: "tag", imageSize: size)
                .font(.system(size: size)).frame(width: size, height: size).accessibilityHidden(true)
        }
    }
}

/// One icon lookup for sidebar rows, tiles, the icon picker and the archive.
struct TabGlyph: View {
    let store: BrowserStore
    let tab: BrowserTab
    var favorite = false
    var siteIconOnly = false
    var style: TabStyleRule?
    var archived = false
    private let spaceID: UUID
    private let chromiumProfile: String?

    init(store: BrowserStore, tab: BrowserTab, favorite: Bool = false, siteIconOnly: Bool = false,
         style: TabStyleRule? = nil, archived: Bool = false) {
        self.store = store
        self.tab = tab
        self.favorite = favorite
        self.siteIconOnly = siteIconOnly
        self.style = style
        self.archived = archived
        spaceID = store.websiteSpace(for: tab)
        chromiumProfile = store.readIndex.profiles[tab.profileID]?.arcProfilePath
    }

    private var customIcon: JSONValue? { siteIconOnly ? nil : tab.arcIcon }
    private struct Page: Equatable {
        let url: URL
        let root: URL
        let scope: UUID
        let chromiumProfile: String?
    }
    private struct Lookup: Equatable {
        let pages: [Page]
        let archivedID: String?
    }
    private struct Request: Equatable {
        let lookup: Lookup?
        let revision: Int
    }
    @State private var loaded: (key: Lookup, image: NSImage)?
    @State private var revision = 0

    private var lookup: Lookup? {
        guard customIcon == nil else { return nil }
        let urls = [tab.url, tab.pinnedURL == tab.url ? nil : tab.pinnedURL].compactMap { $0 }
        let pages = urls.compactMap { text -> Page? in
            guard let url = URL(string: text), let root = FaviconRepository.siteRoot(for: url) else {
                return nil
            }
            let space = store.isolatesWebsite(url, profileID: tab.profileID) ? spaceID : nil
            return Page(
                url: url, root: root, scope: store.faviconScope(profileID: tab.profileID, spaceID: space),
                chromiumProfile: space == nil ? chromiumProfile : nil)
        }
        return Lookup(pages: pages, archivedID: archived ? tab.arcID : nil)
    }

    @ViewBuilder private func glyph(for key: Lookup?) -> some View {
        if let customIcon {
            NativeArcIcon(
                raw: customIcon, fallback: favorite ? "star" : "globe", imageSize: favorite ? 26 : 16)
        } else if let loaded, loaded.key == key {
            Image(nsImage: loaded.image).renderingMode(.original).resizable().interpolation(.high)
                .scaledToFit().frame(
                    width: favorite ? 26 : 16, height: favorite ? 26 : 16).clipped()
        } else if favorite {
            Text(String((URL(string: tab.url)?.host ?? tab.title).prefix(1)).uppercased())
        } else {
            Image(symbol: !archived && tab.location == .pinned ? .pin : .globe)
        }
    }

    var body: some View {
        let key = lookup
        HStack(spacing: 3) {
            style?.prefixIcon(size: favorite ? 18 : 14)
            glyph(for: key).frame(width: favorite ? 26 : 16, height: favorite ? 26 : 16).clipped()
        }.onReceive(store.faviconUpdates) { change in
            if key?.pages.contains(where: {
                $0.scope == change.profileID
                    && ($0.root == change.siteRoot
                        || FaviconRepository.documentURL(for: $0.url) == change.page)
            }) == true {
                revision &+= 1
            }
        }.task(id: Request(lookup: key, revision: revision)) {
            guard let key, let image = await image(for: key), !Task.isCancelled else { return }
            loaded = (key, image)
        }.accessibilityHidden(true)
    }

    private func image(for key: Lookup) async -> NSImage? {
        if let id = key.archivedID {
            for archived in [true, false] {
                if let data = await store.favicons.data(forArcID: id, archived: archived),
                    let image = IconImage.decode(data, maximumPixelSize: 512)
                {
                    return image
                }
            }
        }
        for page in key.pages {
            guard !Task.isCancelled else { return nil }
            if let data = await store.favicons.data(
                for: page.url, profileID: page.scope,
                chromiumProfile: page.chromiumProfile),
                let image = IconImage.decode(data, maximumPixelSize: 512)
            {
                return image
            }
        }
        return nil
    }
}
