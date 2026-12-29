import ArcReplicaDesign
import Combine
import SwiftUI

/// The row the sidebar's own keys rest on. Each row observes it on its own, so moving the ring
/// redraws those two rows and nothing else in the window follows it.
@MainActor
final class SidebarFocus: ObservableObject {
    @Published var row: UUID?
}

/// The keyboard focus ring: a 2pt accent outline, which is not the faint hover fill and not the
/// selected trough.
struct SidebarFocusRing: ViewModifier {
    @ObservedObject var focus: SidebarFocus
    let id: UUID

    func body(content: Content) -> some View {
        content.overlay {
            if focus.row == id {
                RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}
