import SwiftUI

/// 低干擾、高對比、溫暖柔和的感官友善色彩與版面常數
enum SensoryTheme {
    /// 主背景柔和漸層（粉藍至暖奶黃）
    static let backgroundGradient = LinearGradient(
        colors: [
            Color(hex: "#EBF5FF"),
            Color(hex: "#FFF9EE")
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// 畫布底紙（溫暖純淨的柔白，減少純白刺眼眩光）
    static let canvasSurface = Color(hex: "#FFFDF8")
    static let cardSurface = Color(hex: "#FFFFFF")

    /// 高對比深藍灰文字（比純黑更溫和，兼顧清晰度）
    static let primaryInk = Color(hex: "#233345")
    static let secondaryInk = Color(hex: "#5A6B7D")

    /// 筆順導軌顏色
    static let guideTrackColor = Color(hex: "#DCE6F2")
    static let guideDashColor = Color(hex: "#7A99BA")
    static let activePulseColor = Color(hex: "#FF9F43")
    static let completedAccentColor = Color(hex: "#48A868")

    /// 柔和彩虹筆跡色票（飽和但不刺眼）
    static let rainbowHexPalette: [String] = [
        "#FF7B7B",
        "#FFA952",
        "#F5C842",
        "#58C482",
        "#4CA6E8",
        "#8F7EEB"
    ]

    static let cornerRadiusLarge: CGFloat = 28
    static let cornerRadiusMedium: CGFloat = 20
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)

        let r, g, b, a: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b, a) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF, 255)
        case 8:
            (r, g, b, a) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b, a) = (74, 144, 217, 255)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}
