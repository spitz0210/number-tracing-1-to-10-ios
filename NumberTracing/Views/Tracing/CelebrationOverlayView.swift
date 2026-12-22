import SwiftUI

/// 完成數字描寫後的即時正向回饋慶祝畫面（溫和柔和煙火、漂浮泡泡、可愛角色歡呼與貼紙解鎖）
struct CelebrationOverlayView: View {
    let item: NumberItem
    let isFirstUnlock: Bool
    let isAllStickersUnlocked: Bool
    let calmSensoryMode: Bool

    let onReplay: () -> Void
    let onOpenStickers: () -> Void
    let onNextNumber: () -> Void

    @State private var appeared = false
    @State private var cheerBounce = false
    @State private var startTime = Date().timeIntervalSinceReferenceDate

    var body: some View {
        ZStack {
            // 柔和半透明暖色遮罩
            Color(hex: "#1E2D3D")
                .opacity(0.32)
                .ignoresSafeArea()

            // 溫和煙火與上升泡泡特效層
            CelebrationCanvasLayer(startTime: startTime, calmSensoryMode: calmSensoryMode)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            // 置中慶祝獎勵卡片
            VStack(spacing: 20) {
                Text(isFirstUnlock ? "解鎖新貼紙囉！" : "寫得太棒了！")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(item.accentColor)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(item.softBackgroundColor))

                ZStack {
                    Circle()
                        .fill(item.softBackgroundColor)
                        .frame(width: 170, height: 170)
                        .overlay(
                            Circle()
                                .stroke(item.accentColor.opacity(0.35), lineWidth: 4)
                        )

                    UnitIllustrationView(
                        assetName: item.illustrationAssetName,
                        fallbackEmoji: item.stickerEmoji,
                        size: 136
                    )
                    .scaleEffect(cheerBounce ? 1.09 : 0.96)
                    .offset(y: cheerBounce ? -6 : 2)
                }

                VStack(spacing: 8) {
                    Text("數字 \(item.id) 完成！")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)

                    Text("\(item.stickerTitle) ・ \(item.stickerMessage)")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(SensoryTheme.secondaryInk)
                        .multilineTextAlignment(.center)
                }

                // 固定位置、大尺寸圓角按鈕
                HStack(spacing: 14) {
                    Button(action: onReplay) {
                        Label("再寫一次", systemImage: "arrow.counterclockwise")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(SensoryTheme.primaryInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color(hex: "#EEF3F8"))
                            )
                    }

                    Button(action: onOpenStickers) {
                        Label("貼紙冊", systemImage: "star.fill")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(hex: "#8A5A00"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color(hex: "#FFF0C2"))
                            )
                    }

                    Button(action: onNextNumber) {
                        Label(
                            item.id < 10 ? "下一個 (\(item.id + 1))" : (isAllStickersUnlocked ? "玩小遊戲" : "回主選單"),
                            systemImage: item.id < 10 ? "arrow.right.circle.fill" : "sparkles"
                        )
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(item.accentColor)
                        )
                    }
                }
                .padding(.top, 6)
            }
            .padding(28)
            .frame(maxWidth: 540)
            .background(
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(SensoryTheme.cardSurface)
                    .shadow(color: Color.black.opacity(0.14), radius: 24, x: 0, y: 12)
            )
            .padding(24)
            .scaleEffect(appeared ? 1.0 : 0.85)
            .opacity(appeared ? 1.0 : 0.0)
        }
        .onAppear {
            startTime = Date().timeIntervalSinceReferenceDate
            withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
                appeared = true
            }
            if !calmSensoryMode {
                withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                    cheerBounce = true
                }
            }
        }
    }
}

/// 溫和柔和煙火與上升泡泡 Canvas（不劇烈閃爍，保護感官敏感幼童）
private struct CelebrationCanvasLayer: View {
    let startTime: TimeInterval
    let calmSensoryMode: Bool

    private let palette: [Color] = [
        Color(hex: "#FF8A8A"),
        Color(hex: "#FFB85C"),
        Color(hex: "#FFE066"),
        Color(hex: "#6BD498"),
        Color(hex: "#6BB8F2"),
        Color(hex: "#A899F5")
    ]

    var body: some View {
        TimelineView(.animation) { timeline in
            let elapsed = max(0, timeline.date.timeIntervalSinceReferenceDate - startTime)
            Canvas { context, size in
                let bubbleCount = calmSensoryMode ? 12 : 24
                for i in 0..<bubbleCount {
                    let seed = Double(i) * 1.6180339
                    let xRatio = (sin(seed * 7.3) + 1.0) * 0.5
                    let speed = calmSensoryMode ? 32.0 : 58.0
                    let yProgress = (elapsed * speed + Double(i) * 48.0).truncatingRemainder(dividingBy: Double(size.height + 120))
                    let y = size.height + 60 - CGFloat(yProgress)
                    let sway = CGFloat(sin(elapsed * 1.6 + seed)) * 18
                    let x = CGFloat(xRatio) * size.width + sway
                    let r = CGFloat(12 + (i % 4) * 7)

                    let color = palette[i % palette.count]
                    let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(color.opacity(0.28)))
                    context.stroke(Path(ellipseIn: rect), with: .color(color.opacity(0.65)), lineWidth: 1.5)
                }

                // 溫和綻放的柔和煙火花束
                let burstCenters: [(CGFloat, CGFloat, Double)] = [
                    (0.22, 0.28, 0.0),
                    (0.78, 0.25, 0.25),
                    (0.50, 0.18, 0.55)
                ]
                let rays = calmSensoryMode ? 8 : 14

                for (burstIdx, burst) in burstCenters.enumerated() {
                    let cycle = (elapsed + burst.2).truncatingRemainder(dividingBy: 2.6)
                    let progress = min(1.0, cycle / 2.2)
                    let alpha = max(0, 1.0 - progress) * 0.85
                    let maxRadius = min(size.width, size.height) * 0.14
                    let cx = size.width * burst.0
                    let cy = size.height * burst.1

                    for ray in 0..<rays {
                        let angle = (Double(ray) / Double(rays)) * Double.pi * 2.0
                        let dist = CGFloat(progress) * maxRadius
                        let px = cx + CGFloat(cos(angle)) * dist
                        let py = cy + CGFloat(sin(angle)) * dist
                        let dotR: CGFloat = 5.5 * CGFloat(1.0 - progress * 0.45)
                        let color = palette[(ray + burstIdx * 2) % palette.count]
                        let dotRect = CGRect(x: px - dotR, y: py - dotR, width: dotR * 2, height: dotR * 2)
                        context.fill(Path(ellipseIn: dotRect), with: .color(color.opacity(alpha)))
                    }
                }
            }
        }
    }
}
