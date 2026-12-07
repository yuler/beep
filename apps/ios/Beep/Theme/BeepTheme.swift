import SwiftUI

enum BeepTheme {
    static let ground = Color("Ground", bundle: nil)
    // Fallbacks using design tokens when asset colors are absent.
    static let ink = Color(light: SoftColor(hex: 0x0A0A0A), dark: SoftColor(hex: 0xFAFAFA))
    static let gray = Color(light: SoftColor(hex: 0x666666), dark: SoftColor(hex: 0xA1A1A1))
    static let line = Color(light: SoftColor(hex: 0xE5E5E5), dark: SoftColor(hex: 0x262626))
    static let wash = Color(light: SoftColor(hex: 0xF5F5F5), dark: SoftColor(hex: 0x171717))
    static let success = Color(light: SoftColor(hex: 0x16A34A), dark: SoftColor(hex: 0x3DD68C))
    static let warning = Color(light: SoftColor(hex: 0xB7791F), dark: SoftColor(hex: 0xF5C542))
    static let danger = Color(light: SoftColor(hex: 0xDC2626), dark: SoftColor(hex: 0xFF5F57))
}

private struct SoftColor {
    let hex: UInt32
    var r: Double { Double((hex >> 16) & 0xFF) / 255 }
    var g: Double { Double((hex >> 8) & 0xFF) / 255 }
    var b: Double { Double(hex & 0xFF) / 255 }
}

private extension Color {
    init(light: SoftColor, dark: SoftColor) {
        self.init(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.r, green: c.g, blue: c.b, alpha: 1)
        })
    }
}
