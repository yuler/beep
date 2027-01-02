import SwiftUI

/// Monochrome palette with iOS Inset Grouped surfaces and rounded corners.
/// Liquid Glass is reserved for system layers (toolbar, search, menus, toast).
enum BeepTheme {
    // Surfaces
    static let ground = Color(light: 0xF2F2F7, dark: 0x000000)
    static let card = Color(light: 0xFFFFFF, dark: 0x1C1C1E)
    static let sheetBackground = Color(light: 0xF2F2F7, dark: 0x1C1C1E)
    static let sheetCard = Color(light: 0xFFFFFF, dark: 0x2C2C2E)

    // Ink & neutral grays
    static let ink = Color(light: 0x0A0A0A, dark: 0xFAFAFA)
    static let inkForeground = Color(light: 0xFFFFFF, dark: 0x0A0A0A)
    static let gray = Color(light: 0x6E6E73, dark: 0x9A9AA0)
    static let graySubtle = Color(light: 0x8E8E93, dark: 0x6E6E73)
    static let line = Color(light: 0x000000, lightAlpha: 0.08, dark: 0xFFFFFF, darkAlpha: 0.09)

    // Segmented control
    static let segmentedBackground = Color(light: 0x000000, lightAlpha: 0.06, dark: 0xFFFFFF, darkAlpha: 0.10)
    static let segmentedThumb = Color(light: 0xFFFFFF, dark: 0x3A3A3C)

    // Semantic status
    static let success = Color(light: 0x16A34A, dark: 0x3DD68C)
    static let warning = Color(light: 0xB7791F, dark: 0xF5C542)
    static let danger = Color(light: 0xDC2626, dark: 0xFF5F57)

    // Radii
    static let cardRadius: CGFloat = 16
    static let noticeRadius: CGFloat = 14
    static let emptyBoxRadius: CGFloat = 20
}

private extension Color {
    init(light: UInt32, lightAlpha: CGFloat = 1, dark: UInt32, darkAlpha: CGFloat = 1) {
        self.init(uiColor: UIColor { traits in
            let isDark = traits.userInterfaceStyle == .dark
            let hex = isDark ? dark : light
            let alpha = isDark ? darkAlpha : lightAlpha
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: alpha
            )
        })
    }
}
