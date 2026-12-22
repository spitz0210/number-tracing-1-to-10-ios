import SwiftUI
import UIKit

/// 吉卜力水彩繪本風格單位插畫元件（若找不到圖片資產則自動優雅降級為 Emoji）
struct UnitIllustrationView: View {
    let assetName: String
    let fallbackEmoji: String
    let size: CGFloat
    var showSoftShadow: Bool = true

    var body: some View {
        Group {
            if UIImage(named: assetName) != nil {
                Image(assetName)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .shadow(
                        color: showSoftShadow ? Color(hex: "#5A4634").opacity(0.12) : .clear,
                        radius: 6,
                        x: 0,
                        y: 3
                    )
            } else {
                Text(fallbackEmoji)
                    .font(.system(size: size * 0.72))
                    .frame(width: size, height: size)
            }
        }
    }
}
