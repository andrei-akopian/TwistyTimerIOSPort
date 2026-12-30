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
    /// Hero rounded numeric font for the stopwatch display.
    static func timerDisplay(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .rounded).monospacedDigit()
    }
}

extension AppTheme {
    var gradientStartColor: Color {
        isSystemAdaptive ? Color(.systemGroupedBackground) : Color(hex: gradientStart)
    }
    var gradientEndColor: Color {
        isSystemAdaptive ? Color(.systemGroupedBackground) : Color(hex: gradientEnd)
    }
    var accentColor: Color {
        isSystemAdaptive ? Color.accentColor : Color(hex: accent)
    }
    var baseTimerTextColor: Color {
        isSystemAdaptive ? Color.primary : Color(hex: timerText)
    }
    var secondaryTimerTextColor: Color {
        isSystemAdaptive ? Color.secondary : Color(hex: timerText).opacity(0.78)
    }
    var chartAllTimesColor: Color {
        isSystemAdaptive ? Color.primary : Color(hex: chartAllTimes)
    }
    var chartBestTimesColor: Color {
        isSystemAdaptive ? Color.orange : Color(hex: chartBestTimes)
    }
    var chartExtra1Color: Color {
        isSystemAdaptive ? Color.red : Color(hex: chartExtra1)
    }
    var chartExtra2Color: Color {
        isSystemAdaptive ? Color.green : Color(hex: chartExtra2)
    }
    var chartGridColor: Color {
        isSystemAdaptive ? Color(.separator) : Color(hex: chartGrid).opacity(0.55)
    }
    var chartAxisColor: Color {
        isSystemAdaptive ? Color.secondary : Color(hex: chartAxis)
    }
    var chartTextColor: Color {
        isSystemAdaptive ? Color.primary : Color(hex: chartText)
    }
    var cardBgColor: Color {
        isSystemAdaptive ? Color(.secondarySystemGroupedBackground) : Color(hex: cardBackground)
    }
    var cardBgAltColor: Color {
        isSystemAdaptive ? Color(.tertiarySystemGroupedBackground) : Color(hex: cardBackgroundAlt)
    }
    var cardTextColor: Color {
        isSystemAdaptive ? Color.primary : Color(hex: cardText)
    }
    var cardTextFadedColor: Color {
        isSystemAdaptive ? Color.secondary : Color(hex: cardTextFaded)
    }
    var itemListActionColor: Color {
        isSystemAdaptive ? Color.accentColor : Color(hex: itemListTextAction)
    }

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
        Group {
            if theme.isSystemAdaptive {
                Color(.systemGroupedBackground)
            } else {
                LinearGradient(
                    colors: [theme.gradientStartColor, theme.gradientEndColor],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .ignoresSafeArea()
    }
}
