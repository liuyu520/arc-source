import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct NativeSplitGroupView: View {
    @ObservedObject var store: BrowserStore
    let groupID: UUID
    @State private var preview: [Double]?
    @State private var drag = SplitResizeSession()
    var body: some View {
        if !store.isDisposed, let group = store.state.splitGroups?.first(where: { $0.id == groupID }) {
            GeometryReader { geometry in
                let thickness = ReplicaTheme.paneDividerThickness
                let total = max(
                    1,
                    (group.horizontal ? geometry.size.width : geometry.size.height) - CGFloat(
                        max(0, group.tabIDs.count - 1)) * thickness)
                let weights = fractions(group)
                let horizontal = group.horizontal
                let layout =
                    horizontal ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                layout {
                    ForEach(Array(group.tabIDs.enumerated()), id: \.element) { index, id in
                        let length = total * weights[index]
                        pane(id).frame(width: horizontal ? length : nil, height: horizontal ? nil : length)
                        if index + 1 < group.tabIDs.count {
                            divider(group, index: index, total: total)
                                .frame(
                                    width: horizontal ? thickness : nil, height: horizontal ? nil : thickness
                                )
                                .frame(
                                    maxWidth: horizontal ? nil : .infinity,
                                    maxHeight: horizontal ? .infinity : nil)
                        }
                    }
                }
            }
        }
    }
    @ViewBuilder func pane(_ id: UUID) -> some View {
        if let tab = store.tab(id) {
            let style = store.state.tabStyle(for: tab)
            VStack(spacing: 0) {
                HStack {
                    style?.prefixIcon(size: 14)
                    Text(tab.title).lineLimit(1)
                    Spacer()
                    Button {
                        store.select(id)
                    } label: {
                        Image(symbol: store.selectedTab?.id == id ? .focus : .unfocused)
                    }
                }
                .font(.system(size: 11)).buttonStyle(.plain).padding(9)
                .foregroundStyle(style?.foregroundColor ?? .primary)
                .background { style?.backgroundColor }.background(.regularMaterial)
                BrowserPane(controller: store.controller(tab)).id(id.uuidString + tab.profileID.uuidString)
            }
        } else {
            Text("原 Arc 分屏项目已保留")
        }
    }
    func fractions(_ group: BrowserSplitGroup) -> [Double] {
        if let preview, preview.count == group.tabIDs.count { return preview }
        let values = group.tabIDs.indices.map {
            group.widthFactors.indices.contains($0) ? max(0.01, group.widthFactors[$0]) : 1
        }
        let sum = max(0.01, values.reduce(0, +))
        return values.map { $0 / sum }
    }
    func divider(_ group: BrowserSplitGroup, index: Int, total: CGFloat) -> some View {
        let horizontal = group.horizontal
        return PaneDivider(
            axis: horizontal ? .horizontal : .vertical,
            identifier: InterfaceID.splitDivider(groupID, index: index),
            label: horizontal ? "调整分屏宽度" : "调整分屏高度",
            hint: "拖拽调整分屏，双击均分",
            onBegin: {
                drag.fractions = fractions(group)
                drag.total = total
                return 0
            },
            onChange: { _, growth, _ in
                let next = resized(drag.fractions, growth: growth, total: drag.total, index: index)
                drag.latest = next
                preview = next
            },
            onEnd: { _, growth, _ in
                let next = growth == 0 ? nil : drag.latest
                if let next { commit(next) }
                preview = nil
            },
            onReset: { _ in
                var next = fractions(group)
                guard next.indices.contains(index + 1) else { return }
                let pair = next[index] + next[index + 1]
                next[index] = pair / 2
                next[index + 1] = pair - next[index]
                preview = nil
                commit(next)
            }
        )
    }
    /// Same pair limits as before: neither neighbour drops below 8% of the group.
    func resized(_ start: [Double], growth: CGFloat, total: CGFloat, index: Int) -> [Double] {
        guard start.indices.contains(index + 1) else { return start }
        var next = start
        let delta = Double(growth) / Double(max(total, 1))
        let pair = next[index] + next[index + 1]
        next[index] = min(pair - 0.08, max(0.08, next[index] + delta))
        next[index + 1] = pair - next[index]
        return next
    }
    func commit(_ factors: [Double]) {
        store.change { state in
            if let i = state.splitGroups?.firstIndex(where: { $0.id == groupID }) {
                state.splitGroups?[i].widthFactors = factors
            }
        }
    }
}

/// Holds the gesture start synchronously. SwiftUI state would still be stale on the next drag event.
private final class SplitResizeSession {
    var fractions: [Double] = []
    var total: CGFloat = 1
    var latest: [Double] = []
}
