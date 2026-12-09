import SwiftUI

/// Monochrome tokens from DESIGN.md. Liquid Glass is applied only on system layers
/// (toolbar, search, menus, sheets, alerts, toast, login panel), never on content.
enum BeepTheme {
    static let ground = Color(light: 0xFFFFFF, dark: 0x0A0A0A)
    static let ink = Color(light: 0x0A0A0A, dark: 0xFAFAFA)
    static let inkForeground = Color(light: 0xFFFFFF, dark: 0x0A0A0A)
    static let gray = Color(light: 0x666666, dark: 0xA1A1A1)
    static let graySubtle = Color(light: 0xA3A3A3, dark: 0x6B6B6B)
    static let line = Color(light: 0xE5E5E5, dark: 0x262626)
    static let wash = Color(light: 0xF5F5F5, dark: 0x171717)
    static let success = Color(light: 0x16A34A, dark: 0x3DD68C)
    static let warning = Color(light: 0xB7791F, dark: 0xF5C542)
    static let danger = Color(light: 0xDC2626, dark: 0xFF5F57)

    /// Base controls (buttons, inputs, chips, segmented).
    static let controlRadius: CGFloat = 2
    /// Containers (cards, groups, notices).
    static let containerRadius: CGFloat = 4
}

private extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}
