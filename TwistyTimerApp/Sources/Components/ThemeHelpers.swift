import SwiftUI
import TwistyTimerCore
import UIKit

extension Color {
    /// Parses `#RRGGBB`, `RRGGBB`, `#AARRGGBB`, or `AARRGGBB`.
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let a, r, g, b: Double
        if cleaned.count == 8 {
            a = Double((value >> 24) & 0xFF) / 255.0
            r = Double((value >> 16) & 0xFF) / 255.0
            g = Double((value >> 8) & 0xFF) / 255.0
            b = Double(value & 0xFF) / 255.0
        } else if cleaned.count == 6 {
            a = 1.0
            r = Double((value >> 16) & 0xFF) / 255.0
            g = Double((value >> 8) & 0xFF) / 255.0
            b = Double(value & 0xFF) / 255.0
        } else {
            a = 1.0; r = 0.5; g = 0.5; b = 0.5
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    var toHex6: String {
        let uiColor = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        let ri = Int(max(0, min(255, (r * 255).rounded())))
        let gi = Int(max(0, min(255, (g * 255).rounded())))
        let bi = Int(max(0, min(255, (b * 255).rounded())))
        return String(format: "%02X%02X%02X", ri, gi, bi)
    }
}

extension Font {
    static func quicksand(_ size: CGFloat, bold: Bool = false) -> Font {
        let name = bold ? "Quicksand-Bold" : "Quicksand-Medium"
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        }
        let altName = bold ? "Quicksand_Bold" : "Quicksand_Medium"
        if UIFont(name: altName, size: size) != nil {
            return .custom(altName, size: size)
        }
        return .system(size: size, weight: bold ? .bold : .medium, design: .rounded)
    }
}

extension AppTheme {
    var gradientStartColor: Color { Color(hex: gradientStart) }
    var gradientEndColor: Color { Color(hex: gradientEnd) }
    var actionBarColor: Color { Color(hex: actionBar) }
    var tabBarColor: Color { Color(hex: tabBar) }
    var accentColor: Color { Color(hex: accent) }
    var baseTimerTextColor: Color { Color(hex: timerText) }
    var chartAllTimesColor: Color { Color(hex: chartAllTimes) }
    var chartBestTimesColor: Color { Color(hex: chartBestTimes) }
    var chartExtra1Color: Color { Color(hex: chartExtra1) }
    var chartExtra2Color: Color { Color(hex: chartExtra2) }
    var chartGridColor: Color { Color(hex: chartGrid) }
    var chartAxisColor: Color { Color(hex: chartAxis) }
    var chartTextColor: Color { Color(hex: chartText) }
    var cardBgColor: Color { Color(hex: cardBackground) }
    var cardBgAltColor: Color { Color(hex: cardBackgroundAlt) }
    var cardBgFadedColor: Color { Color(hex: cardBackgroundFaded) }
    var cardDividerColor: Color { Color(hex: cardDivider) }
    var cardTextColor: Color { Color(hex: cardText) }
    var cardTextFadedColor: Color { Color(hex: cardTextFaded) }
    var listBgColor: Color { Color(hex: listBackground) }
    var itemListBgColor: Color { Color(hex: itemListBackground) }
    var itemListSelectedBgColor: Color { Color(hex: itemListBackgroundSelected) }
    var itemListTextColor: Color { Color(hex: itemListText) }
    var itemListActionColor: Color { Color(hex: itemListTextAction) }
    var tabIconFadedColor: Color { Color(hex: tabIconFaded) }

    func timerTextColor(style: TimerTextStyle) -> Color {
        if let hex = style.hexColor {
            return Color(hex: hex)
        }
        return baseTimerTextColor
    }
}

struct ThemeBackgroundView: View {
    let theme: AppTheme

    var body: some View {
        LinearGradient(
            colors: [theme.gradientStartColor, theme.gradientEndColor],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}
