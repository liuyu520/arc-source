import Foundation

/// Shared layout limits; imported themes and sidebar preferences still come from BrowserState.
public enum ReplicaTheme {
    public static let sidebarDefault: CGFloat = 248
    /// Keeps both footer buttons visible. See the sidebar footer layout notes.
    public static let sidebarMinimum: CGFloat = 220
    /// Long titles can use the extra room. A narrower window still reserves the content column.
    public static let sidebarMaximum: CGFloat = 480
    /// Below this, low-priority sidebar labels and section actions use the condensed presentation.
    public static let sidebarCompactLayoutWidth: CGFloat = 190
    public static let contentMinimumWidth: CGFloat = 480
    /// Hit target for the sidebar and split gutters. The drawn line stays thinner.
    public static let paneDividerThickness: CGFloat = 8
    public static let pageCornerRadius: CGFloat = 13
    /// Clears the window edge without dropping the address row below the traffic lights.
    public static let toolbarTopInset: CGFloat = 4
    /// The address row is only as tall as its controls. A second titlebar-sized slot
    /// under it is the empty band between the field and the page.
    public static let toolbarRowMinimum: CGFloat = 28
    public static let toolbarBottomGap: CGFloat = 2
    /// Popovers that hang just under the address row, not under a 54pt chrome slot.
    public static let popoverBelowToolbar: CGFloat = 40
    /// Find and the login picker float on the page. After the address gap was
    /// removed they sat in the site's own header; this keeps that strip clear.
    /// It is not a web-view content inset, and it is not `popoverBelowToolbar`.
    public static let pageTopFloatInset: CGFloat = 36

    /// Clamps a sidebar width. A zero or unknown window width uses only the absolute limits,
    /// so the first layout pass does not collapse an imported preference.
    public static func clampedSidebarWidth(_ width: CGFloat, windowWidth: CGFloat) -> CGFloat {
        let finite = width.isFinite ? width : sidebarDefault
        var upper = sidebarMaximum
        let reserved = sidebarMinimum + contentMinimumWidth + paneDividerThickness
        if windowWidth >= reserved {
            upper = min(sidebarMaximum, windowWidth - contentMinimumWidth - paneDividerThickness)
        }
        if upper < sidebarMinimum { upper = sidebarMinimum }
        return min(max(finite, sidebarMinimum), upper)
    }
}
