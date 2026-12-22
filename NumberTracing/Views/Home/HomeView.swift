import SwiftUI

/// 歡迎與數字 1 至 10 主選單畫面：極簡低干擾、固定位置大圓角卡片、點擊即清晰朗讀數字
struct HomeView: View {
    @Environment(AppStore.self) private var store

    let onSelectNumber: (Int) -> Void
    let onOpenPracticeMode: () -> Void
    let onOpenStickers: () -> Void
    let onOpenMiniGame: () -> Void

    @State private var showParentSettings = false

    var body: some View {
        ZStack {
            SensoryTheme.backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 18) {
                headerBar

                GeometryReader { proxy in
                    let isLandscapeOrWide = proxy.size.width >= 760
                    let columnCount = isLandscapeOrWide ? 5 : 2
                    let columns = Array(
                        repeating: GridItem(.flexible(), spacing: isLandscapeOrWide ? 18 : 14),
                        count: columnCount
                    )

                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: isLandscapeOrWide ? 18 : 14) {
                            ForEach(NumberItem.all) { item in
                                numberMenuCard(item: item, isWide: isLandscapeOrWide)
                            }
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, 6)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 18)
        }
        .sheet(isPresented: $showParentSettings) {
            ParentSettingsView()
        }
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("數字小探險 1–10")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(SensoryTheme.primaryInk)

                Text("選一個數字描寫拿貼紙，或進入運筆練習！")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(SensoryTheme.secondaryInk)
            }

            Spacer()

            // 運筆練習模式固定按鈕（前 2 次淡輪廓 + 後 8 次白底手寫）
            Button {
                AudioManager.shared.playSoftTap(settings: store.settings)
                onOpenPracticeMode()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "pencil.and.outline")
                        .foregroundStyle(Color(hex: "#3A82C9"))
                    Text("運筆練習")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(
                    Capsule()
                        .fill(Color(hex: "#EAF4FF"))
                        .overlay(
                            Capsule()
                                .stroke(Color(hex: "#7FB6EA"), lineWidth: 2)
                        )
                        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                )
            }

            // 貼紙收集冊固定按鈕
            Button {
                AudioManager.shared.playSoftTap(settings: store.settings)
                onOpenStickers()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Color(hex: "#E5A000"))
                    Text("貼紙冊 \(store.unlockedStickerCount)/10")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(
                    Capsule()
                        .fill(Color(hex: "#FFF4CC"))
                        .overlay(
                            Capsule()
                                .stroke(Color(hex: "#F2CF66"), lineWidth: 2)
                        )
                        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                )
            }

            if store.isMiniGameUnlocked {
                Button {
                    AudioManager.shared.playSoftTap(settings: store.settings)
                    onOpenMiniGame()
                } label: {
                    HStack(spacing: 6) {
                        Text("🍎")
                        Text("吃水果")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(
                        Capsule()
                            .fill(Color(hex: "#48A868"))
                            .shadow(color: Color.black.opacity(0.08), radius: 5, x: 0, y: 2)
                    )
                }
            }

            // 家長控制（需長按 2 秒）
            ParentalLockButton(title: "家長專區", systemImage: "lock.fill") {
                AudioManager.shared.playSoftTap(settings: store.settings)
                showParentSettings = true
            }
        }
    }

    private func numberMenuCard(item: NumberItem, isWide: Bool) -> some View {
        let unlocked = store.isUnlocked(item.id)

        return Button {
            AudioManager.shared.playSoftTap(settings: store.settings)
            AudioManager.shared.speak(item.spokenIntro, settings: store.settings)
            onSelectNumber(item.id)
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: isWide ? 8 : 6) {
                    Text("\(item.id)")
                        .font(.system(size: isWide ? 56 : 50, weight: .heavy, design: .rounded))
                        .foregroundStyle(item.accentColor)
                        .minimumScaleFactor(0.7)

                    UnitIllustrationView(
                        assetName: item.illustrationAssetName,
                        fallbackEmoji: item.emoji,
                        size: isWide ? 96 : 84
                    )

                    Text("\(item.taiwanQuantityWord)\(item.measureWord)\(item.objectName)")
                        .font(.system(size: isWide ? 18 : 16, weight: .bold, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, isWide ? 16 : 14)
                .padding(.horizontal, 10)
                .background(
                    RoundedRectangle(cornerRadius: SensoryTheme.cornerRadiusLarge, style: .continuous)
                        .fill(SensoryTheme.cardSurface)
                        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: SensoryTheme.cornerRadiusLarge, style: .continuous)
                        .stroke(
                            unlocked ? SensoryTheme.completedAccentColor.opacity(0.7) : item.accentColor.opacity(0.22),
                            lineWidth: unlocked ? 3 : 2
                        )
                )

                if unlocked {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(SensoryTheme.completedAccentColor)
                        Image(systemName: "star.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color(hex: "#F2B705"))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(Color(hex: "#EAF7EE"))
                    )
                    .padding(10)
                }
            }
        }
        .buttonStyle(GentlePressButtonStyle())
        .accessibilityLabel("數字 \(item.id)，\(item.taiwanQuantityWord)\(item.measureWord)\(item.objectName)\(unlocked ? "，已完成" : "")")
    }
}

/// 溫和無突兀跳動的按鈕按壓回饋樣式
struct GentlePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
