import SwiftUI

enum AppColors {
    static let accent = Color(red: 0.10, green: 0.65, blue: 0.85)

    /// Matches driver screens: light = system grouped, dark = charcoal (see `DriverDashBoardView`).
    static func screenBackground(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color(red: 0.11, green: 0.11, blue: 0.12)
            : Color(uiColor: .systemGroupedBackground)
    }

    /// Card surface tuned for contrast: stronger in light mode, softer in dark mode.
    static func cardBackground(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color(red: 0.16, green: 0.16, blue: 0.18)
            : Color.white
    }

    /// Border tuned per mode so cards separate from page background.
    static func cardBorder(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color.white.opacity(0.10)
            : Color.black.opacity(0.08)
    }

    /// Grouped background in light mode only; prefer `screenBackground(for:)` for adaptive chrome.
    static let background = Color(.systemGroupedBackground)
}
