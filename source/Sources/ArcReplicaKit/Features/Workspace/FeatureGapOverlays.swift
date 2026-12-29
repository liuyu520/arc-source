import AVFoundation
import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct TabVolumeCard: View {
    @ObservedObject var store: BrowserStore
    let tab: BrowserTab
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("标签音量").font(.system(size: 13, weight: .semibold))
                Spacer()
                Button("关闭") { store.volumeTabID = nil }
            }
            Text(tab.title).lineLimit(1).font(.caption)
            Slider(
                value: Binding(
                    get: { store.tab(tab.id)?.playbackVolume ?? tab.playbackVolume },
                    set: { store.setVolume($0, for: tab.id) }),
                in: 0...1)
            Text("只改变这个标签里的音频和视频元素，不代替静音开关。").font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 280)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.xl))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .padding(24)
    }
}

struct PageSummaryCard: View {
    let summary: PageSummary
    let dismiss: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(summary.title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Button("关闭", action: dismiss)
            }
            ScrollView {
                Text(summary.text).font(.system(size: 12)).frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
        }
        .padding(16)
        .frame(width: 420, height: 280)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.xl))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .padding(24)
    }
}

extension SnapshotAnnotation {
    static let previewSize = CGSize(width: 640, height: 400)

    var imageRect: CGRect {
        AVMakeRect(aspectRatio: image.size, insideRect: CGRect(origin: .zero, size: Self.previewSize))
    }

    // Preview and CGImage cropping both use a top-left origin. Keep the source bitmap's resolution.
    private func previewToPixels(_ bitmap: CGImage) -> CGAffineTransform {
        let rect = imageRect
        let sx = CGFloat(bitmap.width) / rect.width
        let sy = CGFloat(bitmap.height) / rect.height
        return CGAffineTransform(a: sx, b: 0, c: 0, d: sy, tx: -rect.minX * sx, ty: -rect.minY * sy)
    }

    func cropped(to selection: CGRect) -> NSImage? {
        let rect = selection.intersection(imageRect)
        guard rect.width > 4, rect.height > 4,
            let bitmap = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
            let crop = bitmap.cropping(to: rect.applying(previewToPixels(bitmap)).integral)
        else { return nil }
        let size = CGSize(
            width: CGFloat(crop.width) * image.size.width / CGFloat(bitmap.width),
            height: CGFloat(crop.height) * image.size.height / CGFloat(bitmap.height))
        return NSImage(cgImage: crop, size: size)
    }

    func flattened(strokes: [[CGPoint]]) -> NSImage {
        guard !strokes.isEmpty, let bitmap = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
            let context = CGContext(
                data: nil, width: bitmap.width, height: bitmap.height, bitsPerComponent: 8,
                bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return image }
        context.draw(bitmap, in: CGRect(x: 0, y: 0, width: bitmap.width, height: bitmap.height))
        context.translateBy(x: 0, y: CGFloat(bitmap.height))
        context.scaleBy(x: 1, y: -1)
        context.concatenate(previewToPixels(bitmap))
        context.setStrokeColor(NSColor.systemRed.cgColor)
        context.setLineWidth(2)
        for stroke in strokes where stroke.count > 1 {
            context.addLines(between: stroke)
            context.strokePath()
        }
        return context.makeImage().map { NSImage(cgImage: $0, size: image.size) } ?? image
    }
}

struct SnapshotAnnotator: View {
    @ObservedObject var store: BrowserStore
    let annotation: SnapshotAnnotation
    @State var strokes: [[CGPoint]] = []
    @State var current: [CGPoint] = []
    @State var crop: CGRect?
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(annotation.cropping ? "局部截图" : "标注").font(.system(size: 13, weight: .semibold))
                Spacer()
                if annotation.cropping {
                    Button("复制选区") { copyCrop() }
                } else {
                    Button("复制") { copy() }
                    Button("放入暂存栏") {
                        store.addTrayImage(annotation.flattened(strokes: strokes), title: "标注")
                    }
                }
                Button("关闭") { store.annotation = nil }
            }
            ZStack {
                Image(nsImage: annotation.image).resizable().scaledToFit()
                Canvas { context, _ in
                    context.clip(to: Path(annotation.imageRect))
                    for stroke in strokes + (current.isEmpty ? [] : [current]) {
                        var path = Path()
                        guard let first = stroke.first else { continue }
                        path.move(to: first)
                        for point in stroke.dropFirst() { path.addLine(to: point) }
                        context.stroke(path, with: .color(.red), lineWidth: 2)
                    }
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if annotation.cropping {
                            let origin = CGPoint(
                                x: min(value.startLocation.x, value.location.x),
                                y: min(value.startLocation.y, value.location.y))
                            crop = CGRect(
                                origin: origin,
                                size: CGSize(
                                    width: abs(value.location.x - value.startLocation.x),
                                    height: abs(value.location.y - value.startLocation.y))
                            ).intersection(annotation.imageRect)
                        } else {
                            current.append(value.location)
                        }
                    }
                    .onEnded { _ in
                        if annotation.cropping { return }
                        if current.count > 1 { strokes.append(current) }
                        current = []
                    }
            )
            .overlay {
                if let crop, !crop.isNull {
                    Rectangle().path(in: crop).stroke(.blue, lineWidth: 2)
                }
            }
            .frame(width: SnapshotAnnotation.previewSize.width, height: SnapshotAnnotation.previewSize.height)
            .background(Fill.subtle, in: RoundedRectangle(cornerRadius: Radius.sm))
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.xxl))
    }

    private func copyCrop() {
        guard let crop, let image = annotation.cropped(to: crop) else {
            store.message = "先拖出一个区域。"
            return
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects([image])
        store.message = "已复制局部截图。"
    }

    private func copy() {
        let image = annotation.flattened(strokes: strokes)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects([image])
        store.message = "已复制标注后的截图。"
    }

}

struct MiniPlayerBar: View {
    @ObservedObject var store: BrowserStore
    var body: some View {
        let playing = store.state.tabs.filter { store.playingTabIDs.contains($0.id) }
        HStack(spacing: 10) {
            Image(symbol: .playing)
            if playing.isEmpty {
                Text("当前没有在播放的标签").font(.system(size: 12))
            } else {
                ForEach(playing.prefix(3)) { tab in
                    Button(tab.title) { store.select(tab.id) }
                        .buttonStyle(.plain)
                        .lineLimit(1)
                    Button(tab.isMuted ? "取消静音" : "静音") { store.perform(.muteTab, target: tab.id) }
                        .buttonStyle(.plain)
                        .font(.caption)
                    Slider(
                        value: Binding(
                            get: { store.tab(tab.id)?.playbackVolume ?? 1 },
                            set: { store.setVolume($0, for: tab.id) }),
                        in: 0...1
                    ).frame(width: 80)
                }
            }
            Spacer(minLength: 0)
            Button("关闭") { store.miniPlayerVisible = false }.font(.caption)
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(.regularMaterial, in: Capsule())
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

struct AppTrayBar: View {
    @ObservedObject var store: BrowserStore
    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            HStack {
                Text("暂存").font(.system(size: 12, weight: .semibold))
                Button("关闭") { store.trayVisible = false }.font(.caption)
            }
            let files = store.state.trayFiles ?? []
            if files.isEmpty {
                Text("截图标注后可以放进这里。").font(.caption).foregroundStyle(.secondary)
            }
            ForEach(files) { file in
                HStack {
                    Text(file.title).lineLimit(1).font(.caption)
                    Spacer()
                    Button("打开") {
                        NSWorkspace.shared.open(store.trayDirectory.appendingPathComponent(file.filename))
                    }.font(.caption)
                    Button("移除") { store.removeTrayFile(file.id) }.font(.caption)
                }
            }
        }
        .padding(12)
        .frame(width: 220)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.lg))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        .padding(.trailing, 12)
    }
}

struct SidebarPreviewCard: View {
    @ObservedObject var store: BrowserStore
    let tab: BrowserTab
    let leading: CGFloat
    @State var image: NSImage?
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(tab.title).font(.system(size: 12, weight: .semibold)).lineLimit(2)
            if let domain = SidebarHoverTip.domainLine(
                [tab.displayHost].compactMap { $0 }, title: tab.title)
            {
                Text(domain).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
            }
            if let image {
                Image(nsImage: image).resizable().scaledToFit().frame(maxHeight: 120)
            }
        }
        .padding(10)
        .frame(width: 220)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.lg))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.leading, leading)
        .padding(.top, 80)
        .allowsHitTesting(false)
        .task(id: tab.id) {
            // The page is already on screen, including after this tab becomes the
            // selection or joins the open split while the card is still mounted.
            guard !store.contentAlreadyShows(tab.id),
                let page = store.controllers[tab.id] as? WebController
            else { return }
            page.takeSnapshot { shot in
                Task { @MainActor in
                    guard !store.contentAlreadyShows(tab.id) else { return }
                    image = shot
                }
            }
        }
    }
}

struct CanvasLibraryView: View {
    @ObservedObject var store: BrowserStore
    var filter: String
    @State var selection: UUID?
    @State var strokes: [CanvasStroke] = []
    @State var current: [CGPoint] = []
    private let canvasSize = CGSize(width: 480, height: 300)
    var canvases: [LocalCanvas] {
        (store.state.canvases ?? []).filter { canvas in
            canvas.profileID == store.state.currentSpace.profileID
                && (filter.isEmpty || canvas.title.localizedCaseInsensitiveContains(filter))
        }
    }
    var body: some View {
        HStack(spacing: 0) {
            List(canvases) { canvas in
                Button(canvas.title) {
                    selection = canvas.id
                    load(canvas)
                }.buttonStyle(.plain)
            }.frame(width: 160)
            VStack(alignment: .leading) {
                ZStack {
                    Color.white
                    Canvas { context, _ in
                        func draw(_ points: [CGPoint]) {
                            var path = Path()
                            guard let first = points.first else { return }
                            path.move(to: first)
                            for point in points.dropFirst() { path.addLine(to: point) }
                            context.stroke(path, with: .color(.black), lineWidth: 2)
                        }
                        for stroke in strokes {
                            draw(
                                zip(stroke.xs, stroke.ys).map {
                                    CGPoint(x: $0 * canvasSize.width, y: $1 * canvasSize.height)
                                })
                        }
                        draw(current)
                    }
                }
                .frame(width: canvasSize.width, height: canvasSize.height)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in current.append(value.location) }
                        .onEnded { value in
                            if current.last != value.location { current.append(value.location) }
                            if current.count > 1, strokes.count < LocalCanvas.strokeLimit {
                                strokes.append(CanvasStroke(sampling: current, in: canvasSize))
                            }
                            current = []
                        }
                )
                .allowsHitTesting(selection != nil && strokes.count < LocalCanvas.strokeLimit)
                if strokes.count >= LocalCanvas.strokeLimit {
                    Text("已达到每页 \(LocalCanvas.strokeLimit) 笔的上限。").font(.caption)
                }
                Button("保存画布") { save() }.disabled(selection == nil)
            }.padding(12)
        }
        .onAppear {
            if let first = canvases.first {
                selection = first.id
                load(first)
            }
        }
    }
    func load(_ canvas: LocalCanvas) {
        strokes = canvas.strokes
    }
    func save() {
        guard let id = selection else { return }
        let kept = strokes
        store.change { state in
            guard let index = state.canvases?.firstIndex(where: { $0.id == id }) else { return }
            state.canvases?[index].strokes = kept
            state.canvases?[index].updatedAt = Date()
        }
    }
}

struct NotesLibraryView: View {
    @ObservedObject var store: BrowserStore
    var filter: String
    @State var selection: UUID?
    @State var title = ""
    @State var bodyText = ""
    var notes: [LocalNote] {
        (store.state.notes ?? []).filter { note in
            note.profileID == store.state.currentSpace.profileID
                && (filter.isEmpty || (note.title + note.body).localizedCaseInsensitiveContains(filter))
        }
    }
    var body: some View {
        HStack(spacing: 0) {
            List(notes) { note in
                Button(note.title) {
                    selection = note.id
                    load(note.id)
                }.buttonStyle(.plain)
            }.frame(width: 180)
            VStack(alignment: .leading) {
                TextField("标题", text: $title)
                TextEditor(text: $bodyText).font(.system(size: 13))
                Button("保存笔记") { save() }.disabled(selection == nil)
            }.padding(12)
        }
        .onAppear { load(notes.first?.id) }
    }
    func load(_ id: UUID?) {
        guard let note = notes.first(where: { $0.id == id }) else { return }
        title = note.title
        bodyText = note.body
    }
    func save() {
        guard let id = selection else { return }
        let nextTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !nextTitle.isEmpty else { return }
        store.change { state in
            guard let index = state.notes?.firstIndex(where: { $0.id == id }) else { return }
            state.notes?[index].title = nextTitle
            state.notes?[index].body = bodyText
            state.notes?[index].updatedAt = Date()
        }
    }
}

struct FilesLibraryView: View {
    @ObservedObject var store: BrowserStore
    var filter: String
    var directory: URL {
        if let path = store.state.profiles.first(where: { $0.id == store.state.currentSpace.profileID })?
            .downloadDirectory, !path.isEmpty
        {
            return URL(fileURLWithPath: path)
        }
        return FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
    }
    var files: [URL] {
        let names =
            (try? FileManager.default.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        return Array(
            names.filter { filter.isEmpty || $0.lastPathComponent.localizedCaseInsensitiveContains(filter) }
                .prefix(200))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            let shots = (store.state.trayFiles ?? []).filter {
                filter.isEmpty || $0.title.localizedCaseInsensitiveContains(filter)
            }
            if !shots.isEmpty {
                Text("截图").font(.caption).foregroundStyle(.secondary)
                ForEach(shots) { file in
                    HStack {
                        Text(file.title).lineLimit(1)
                        Spacer()
                        Button("打开") {
                            NSWorkspace.shared.open(store.trayDirectory.appendingPathComponent(file.filename))
                        }
                    }
                }
            }
            Text(directory.path).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            List(files, id: \.path) { file in
                HStack {
                    Text(file.lastPathComponent).lineLimit(1)
                    Spacer()
                    Button("打开") { NSWorkspace.shared.open(file) }
                }
            }
        }.padding(.horizontal, 12)
    }
}
