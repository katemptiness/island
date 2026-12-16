import SwiftUI

/// Shared measurements and colors for the dark island.
enum Theme {
    enum Tide {
        static let width: CGFloat = 380
        static let shoulder: CGFloat = 46
        static let tabHeight: CGFloat = 44
        static let lensWidth: CGFloat = 94
        static let iconWidth: CGFloat = 47
        static let selection = Animation.spring(duration: 0.41, bounce: 0.16)
        static let open = Animation.timingCurve(0.18, 0.78, 0.24, 1, duration: 0.54)
        static let close = Animation.easeInOut(duration: 0.35)
        static let glint = Spring(response: 0.14, dampingRatio: 1)
    }

    /// Spacing scale. `edge` is the container inset shared by every tab.
    enum Spacing {
        /// Container inset: horizontal padding and bottom padding of each tab.
        static let edge: CGFloat = 24
        /// Gap between major blocks within a tab (e.g. header → content).
        static let section: CGFloat = 12
        /// Tighter grouping inside a block.
        static let tight: CGFloat = 8
        /// Hairline gap between closely-related lines.
        static let element: CGFloat = 4
        /// Gap between the tab bar and the content below it.
        static let afterTabs: CGFloat = 10
        /// Breathing room between the notch and the tab bar.
        static let belowNotch: CGFloat = 2
    }

    /// Corner radii.
    enum Radius {
        /// Text fields and inline inputs.
        static let field: CGFloat = 12
        /// Tiles such as album artwork.
        static let tile: CGFloat = 14
    }

    /// Foreground (text/icon) colors, by emphasis. All are white at decreasing
    /// opacity so hierarchy reads on the black island.
    enum Text {
        static let primary = Color.white
        static let secondary = Color.white.opacity(0.82)
        static let tertiary = Color.white.opacity(0.72)
        static let faint = Color.white.opacity(0.64)
    }

    /// Background fills painted over the black island.
    enum Fill {
        /// Subtle surface: input backgrounds, artwork placeholder.
        static let subtle = Color.white.opacity(0.10)
        /// Unfilled portion of a progress track.
        static let track = Color.white.opacity(0.15)
        /// Filled portion of a progress track.
        static let bar = Color.white.opacity(0.85)
    }

    /// Accent used for tappable text (e.g. "Retry").
    static let accent = Color(red: 0.56, green: 0.81, blue: 1)
    /// Warnings and permission prompts.
    static let warn = Color.orange
    /// Weekend day numbers in the calendar.
    static let weekend = Color(red: 1, green: 0.68, blue: 0.6)
    static let today = Color(red: 1, green: 0.87, blue: 0.74)

    /// Type scale. Names map to roles, not pixel sizes, so call sites read as
    /// intent. `emphasized` variants add weight at the same size.
    enum Font {
        /// Large readout, e.g. the current temperature.
        static let display = SwiftUI.Font.system(size: 36, weight: .medium)
        /// A tab's primary heading (month or city).
        static let heading = SwiftUI.Font.system(size: 16, weight: .semibold)
        /// Default body text.
        static let body = SwiftUI.Font.system(size: 13)
        /// 12pt subheads (search results, list items).
        static let subhead = SwiftUI.Font.system(size: 12)
        static let subheadEmphasized = SwiftUI.Font.system(size: 12, weight: .medium)
        /// 11pt supporting text (conditions, artist, tab labels).
        static let footnote = SwiftUI.Font.system(size: 11)
        static let footnoteEmphasized = SwiftUI.Font.system(size: 11, weight: .medium)
        /// 10pt captions.
        static let caption = SwiftUI.Font.system(size: 10)
        static let captionEmphasized = SwiftUI.Font.system(size: 10, weight: .medium)
    }
}
