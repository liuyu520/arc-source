import AppKit
import ArcReplicaCore
import Foundation

extension BrowserStore {
    /// ↑↓ walk the rows, ←→ fold folders, Return opens, Space previews, ⌫ closes, Esc drops the ring.
    ///
    /// Called only while the sidebar is the keyboard target and no Type Travel query is typed. Keys
    /// that are none of these go back to the page. So do these keys when no row is rested on and
    /// there is nothing to open, fold or close.
    func consumeSidebarRowKey(_ event: NSEvent) -> Bool {
        struct Stop {
            let entry: SidebarEntry
            let depth: Int
        }
        let stops: [Stop] = SidebarListRow.rows(in: self).compactMap {
            guard case .entry(let entry, let depth) = $0, entry.kind != .preserved else { return nil }
            return Stop(entry: entry, depth: depth)
        }
        guard !stops.isEmpty else { return false }
        let rested = stops.firstIndex { $0.entry.id == sidebarFocus.row }
        func rest(on id: UUID) {
            if let old = sidebarFocus.row, old != id { scheduleSidebarPreview(old, hovering: false) }
            sidebarFocus.row = id
        }
        func setCollapsed(_ id: UUID, _ collapsed: Bool) {
            change { $0.setFolderCollapsed([id], collapsed) }
        }
        // No row yet: the current tab is where the walk starts, or the first or last row without one.
        func walk(_ step: Int) {
            let next: Int
            if let rested {
                next = rested + step
            } else {
                next =
                    selectedTab.flatMap { $0.id }.flatMap { id in stops.firstIndex { $0.entry.id == id } }
                    ?? (step > 0 ? 0 : stops.count - 1)
            }
            rest(on: stops[min(max(next, 0), stops.count - 1)].entry.id)
        }
        // The folder one level above this row.
        func parent(of stop: Stop) -> Stop? {
            stops.prefix(rested ?? 0).last { $0.depth == stop.depth - 1 }
        }

        switch event.keyCode {
        case 125, 126:
            walk(event.keyCode == 125 ? 1 : -1)
            return true
        case 53:
            guard rested != nil else { return false }
            if let old = sidebarFocus.row { scheduleSidebarPreview(old, hovering: false) }
            sidebarFocus.row = nil
            return true
        default: break
        }
        guard let rested else {
            if sidebarFocus.row != nil { sidebarFocus.row = nil }
            return false
        }
        let stop = stops[rested]
        let collapsed = state.folders.first { $0.id == stop.entry.id }?.collapsed
        switch event.keyCode {
        case 123:  // left
            if stop.entry.kind == .folder {
                if collapsed == false {
                    setCollapsed(stop.entry.id, true)
                } else if let parent = parent(of: stop) {
                    rest(on: parent.entry.id)
                }
            } else if let parent = parent(of: stop) {
                rest(on: parent.entry.id)
            }
            return true
        case 124:  // right
            if stop.entry.kind == .folder {
                if collapsed == true {
                    setCollapsed(stop.entry.id, false)
                } else if rested + 1 < stops.count, stops[rested + 1].depth == stop.depth + 1 {
                    rest(on: stops[rested + 1].entry.id)
                }
            }
            return true
        case 36, 76:  // return, enter
            switch stop.entry.kind {
            case .folder: setCollapsed(stop.entry.id, collapsed != true)
            default: select(stop.entry.id)
            }
            return true
        case 49:  // space
            switch stop.entry.kind {
            case .tab: toggleSidebarPreview(stop.entry.id)
            case .folder: setCollapsed(stop.entry.id, collapsed != true)
            default: break
            }
            return true
        case 51, 117:  // delete, forward delete
            guard stop.entry.kind == .tab else { return true }
            perform(.closeTab, target: stop.entry.id)
            return true
        default:
            return false
        }
    }

    /// Space on a rested row: the thumbnail a hover shows, without waiting for a pointer. Space
    /// again puts it away.
    func toggleSidebarPreview(_ id: UUID) {
        if sidebarPreviewTabID == id {
            sidebarPreviewTabID = nil
            return
        }
        scheduleSidebarPreview(id, hovering: true)
    }
}
