import SwiftUI

/// 專屬貼紙收集冊（Sticker Book）：完成 1 至 10 即可解鎖全部貼紙與「餵小動物吃餅乾」互動小遊戲
struct StickerBookView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let onOpenMiniGame: () -> Void
    let onPracticeNumber: (Int) -> Void

    @State private var bouncingStickerId: Int?

    var body: some View {
        ZStack {
            SensoryTheme.backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 18) {
                topBar

                miniGameBanner

                GeometryReader { proxy in
                    let isWide = proxy.size.width >= 760
                    let columns = Array(
                        repeating: GridItem(.flexible(), spacing: 16),
                        count: isWide ? 5 : 2
                    )

                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(NumberItem.all) { item in
                                stickerCard(item: item)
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
        .navigationBarBackButtonHidden(true)
    }

    private var topBar: some View {
        HStack {
            Button {
                AudioManager.shared.playSoftTap(settings: store.settings)
                dismiss()
            } label: {
                Label("回主選單", systemImage: "chevron.left")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(SensoryTheme.primaryInk)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(
                        Capsule()
                            .fill(SensoryTheme.cardSurface)
                            .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                    )
            }

            Spacer()

            VStack(spacing: 4) {
                Text("我的貼紙收集冊")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(SensoryTheme.primaryInk)

                Text("已收集 \(store.unlockedStickerCount) / 10 張可愛貼紙")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(SensoryTheme.secondaryInk)
            }

            Spacer()

            // 視覺對稱佔位
            Color.clear
                .frame(width: 112, height: 1)
        }
    }

    private var miniGameBanner: some View {
        HStack(spacing: 16) {
            Text(store.isMiniGameUnlocked ? "🍪" : "🎁")
                .font(.system(size: 40))

            VStack(alignment: .leading, spacing: 4) {
                Text(store.isMiniGameUnlocked ? "全部 10 張收集完成！小遊戲解鎖囉！" : "收集滿 10 張貼紙，就能玩「餵小動物吃餅乾」！")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(SensoryTheme.primaryInk)

                ProgressView(value: Double(store.unlockedStickerCount), total: 10.0)
                    .tint(Color(hex: "#48A868"))
                    .scaleEffect(x: 1, y: 1.6, anchor: .center)
            }

            Spacer()

            if store.isMiniGameUnlocked {
                Button {
                    AudioManager.shared.playCelebrationChime(settings: store.settings)
                    onOpenMiniGame()
                } label: {
                    Label("開始餵餅乾", systemImage: "play.fill")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 13)
                        .background(
                            Capsule()
                                .fill(Color(hex: "#48A868"))
                        )
                }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(store.isMiniGameUnlocked ? Color(hex: "#EAF7EE") : Color(hex: "#FFF8E1"))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(
                            store.isMiniGameUnlocked ? Color(hex: "#48A868").opacity(0.45) : Color(hex: "#F2CF66"),
                            lineWidth: 2
                        )
                )
        )
    }

    private func stickerCard(item: NumberItem) -> some View {
        let unlocked = store.isUnlocked(item.id)
        let isBouncing = (bouncingStickerId == item.id)

        return Button {
            if unlocked {
                bouncingStickerId = item.id
                AudioManager.shared.playCountNote(step: item.id, settings: store.settings)
                AudioManager.shared.speak("Number \(item.englishWord), \(item.englishStickerTitle)! \(item.englishStickerCheer)", settings: store.settings)
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(350))
                    if bouncingStickerId == item.id {
                        bouncingStickerId = nil
                    }
                }
            } else {
                AudioManager.shared.playSoftTap(settings: store.settings)
                AudioManager.shared.speak("Write number \(item.englishWord) to unlock the \(item.englishStickerTitle) sticker!", settings: store.settings)
                onPracticeNumber(item.id)
            }
        } label: {
            VStack(spacing: 10) {
                HStack {
                    Text("數字 \(item.id)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(unlocked ? item.accentColor : SensoryTheme.secondaryInk)
                    Spacer()
                    if unlocked {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Color(hex: "#F2B705"))
                    }
                }

                ZStack {
                    Circle()
                        .fill(unlocked ? item.softBackgroundColor : Color(hex: "#F1F5F9"))
                        .frame(width: 84, height: 84)
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    unlocked ? item.accentColor.opacity(0.4) : Color(hex: "#CBD5E1"),
                                    style: StrokeStyle(lineWidth: 2, dash: unlocked ? [] : [6, 6])
                                )
                        )

                    Text(unlocked ? item.stickerEmoji : "❓")
                        .font(.system(size: unlocked ? 48 : 34))
                        .opacity(unlocked ? 1.0 : 0.45)
                        .scaleEffect(isBouncing ? 1.2 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: isBouncing)
                }

                Text(unlocked ? item.stickerTitle : "去寫數字 \(item.id)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(unlocked ? SensoryTheme.primaryInk : SensoryTheme.secondaryInk)
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(SensoryTheme.cardSurface)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
            )
        }
        .buttonStyle(GentlePressButtonStyle())
    }
}
