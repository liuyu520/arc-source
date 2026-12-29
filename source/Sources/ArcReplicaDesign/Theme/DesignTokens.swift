import AppKit
import SwiftUI

/// Paint for the browser chrome, named once. `ReplicaTheme` holds the layout limits; the values
/// here are what the chrome is drawn with, so a color or a corner is changed in one place.
///
/// The application pins itself to the light appearance (see `AppDelegate`), so these are fixed
/// values. Making them appearance-aware is a separate change that also has to retint the
/// Space background; flipping the ink alone would put white text on a pastel tint.

/// Text and glyph colors over the tinted chrome.
public enum Ink {
    /// Strong text on a light chrome surface.
    public static let primary = Color.black.opacity(0.9)
    /// Row titles at rest and the address host.
    public static let secondary = Color.black.opacity(0.7)
    /// Placeholders, footer glyphs and media-state marks.
    public static let tertiary = Color.black.opacity(0.5)
    /// Section labels, shortcut hints and the softest text.
    public static let quaternary = Color.black.opacity(0.4)

    /// All text and template glyphs on a selected sidebar tab share the same white ink.
    public static func selected(_ selected: Bool, otherwise resting: Color = secondary) -> Color {
        selected ? .white : resting
    }
}

/// Surfaces drawn over the Space tint.
public enum Surface {
    /// Input fields: the address pill and the sidebar search field.
    public static let field = Color.white.opacity(0.34)
    /// The row under the pointer.
    public static let hover = Color.white.opacity(0.32)
    /// A favorite tile at rest, and the same tile under the pointer.
    public static let tile = Color.white.opacity(0.42)
    public static let tileHover = Color.white.opacity(0.56)
    /// Light backing for the type-travel capsule and split-pane headers.
    public static let selected = Color.white.opacity(0.78)
    /// Opaque so the active tab reads the same in every Space.
    public static let selectedTabHex = "4C2E78"
    public static let selectedTab = Color(hex: selectedTabHex)
    /// A thin light edge that lifts a white surface off the tint.
    public static let edge = Color.white.opacity(0.5)
}

/// One-pixel rules. A line is always lighter than the text it separates.
public enum Line {
    /// The page card edge, the QR card edge and floating panels.
    public static let hairline = Color.black.opacity(0.07)
    /// A control grouping line inside the chrome.
    public static let separator = Color.black.opacity(0.15)
}

/// Black overlays: what dims the chrome, and what marks a chosen row.
public enum Fill {
    /// The chosen palette row, a keycap and a recessed well inside a panel.
    public static let subtle = Color.black.opacity(0.055)
    /// A divider between sidebar sections.
    public static let divider = Color.black.opacity(0.09)
    /// Behind the command palette. The page stays readable but steps back.
    public static let scrim = Color.black.opacity(0.16)
    /// Behind Peek.
    public static let scrimDeep = Color.black.opacity(0.25)
}

/// Corner radii. Seven steps replace the eleven unrelated values the chrome used to mix.
public enum Radius {
    /// Keycaps and color swatches.
    public static let xs: CGFloat = 4
    /// Fields, wells and rows.
    public static let sm: CGFloat = 8
    /// The sidebar search field and the find bar.
    public static let md: CGFloat = 10
    /// Material cards.
    public static let lg: CGFloat = 12
    /// Floating panels.
    public static let xl: CGFloat = 14
    /// Favorite tiles and the command palette.
    public static let xxl: CGFloat = 16
    /// Start-page artwork.
    public static let hero: CGFloat = 30
}

/// A shadow described once, so the lift of a surface is not retyped at each use.
public struct DropShadow: Equatable {
    public let color: Color
    public let radius: CGFloat
    public let y: CGFloat

    private init(color: Color, radius: CGFloat, y: CGFloat) {
        self.color = color
        self.radius = radius
        self.y = y
    }

    /// The selected sidebar row lifting off the tint.
    public static let row = DropShadow(color: .black.opacity(0.08), radius: 1.5, y: 0.5)
    /// The page card over the chrome. It stays inside the 10pt gutter beside the page: the
    /// window check samples that gutter 5pt from the edge and expects the pure Space color.
    public static let card = DropShadow(color: .black.opacity(0.1), radius: 2.5, y: 1)
    /// Floating controls: the QR card.
    public static let floating = DropShadow(color: .black.opacity(0.12), radius: 18, y: 8)
    /// A modal panel over a scrim.
    public static let panel = DropShadow(color: .black.opacity(0.18), radius: 40, y: 18)
}

/// Runs `body` animated, unless the user asked for less motion. For scrolls and jumps that
/// are not tied to a view's own `value`; a view that animates its own state uses `motionAnimation`.
public func withMotion<T>(_ animation: Animation? = Motion.standard, _ body: () throws -> T) rethrows -> T {
    if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { return try body() }
    return try withAnimation(animation, body)
}

extension View {
    /// A `nil` drop draws nothing, so a view can pick its shadow with an optional.
    public func shadow(_ drop: DropShadow?) -> some View {
        shadow(color: drop?.color ?? .clear, radius: drop?.radius ?? 0, y: drop?.y ?? 0)
    }
}

/// Point sizes. Text in the chrome is one of these; weight and design vary per use.
public enum TypeScale {
    /// Section labels, keycaps, media-state glyphs.
    public static let caption: CGFloat = 10
    /// Sidebar rows, the address host.
    public static let body: CGFloat = 12
    /// Toolbar glyphs, palette rows, settings body.
    public static let callout: CGFloat = 13
    /// Sidebar section wordmarks.
    public static let headline: CGFloat = 15
    /// Sheet and settings titles.
    public static let title: CGFloat = 20
}

/// Durations the chrome animates over.
public enum Motion {
    /// Hover and selection feedback.
    public static let quick = Animation.easeOut(duration: 0.12)
    /// Panels, palette rows and sheets.
    public static let standard = Animation.spring(response: 0.28, dampingFraction: 0.86)
}

extension View {
    /// Animates `animation` for a change of `value`, unless the user asked for less motion.
    /// Reduced Motion is a system setting; each view still has to opt its own animation out.
    public func motionAnimation<V: Equatable>(_ animation: Animation?, value: V) -> some View {
        modifier(MotionAnimation(animation: animation, value: value))
    }
}

private struct MotionAnimation<V: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let animation: Animation?
    let value: V

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}
