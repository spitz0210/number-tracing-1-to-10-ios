import SwiftUI

/// 核心數字描寫練習介面：針對 iPad 寬螢幕最佳化，維持固定且高度可預測的版面配置
struct TracingView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var currentNumber: Int
    let onNavigateToStickers: () -> Void
    let onNavigateToMiniGame: () -> Void

    init(
        currentNumber: Int,
        onNavigateToStickers: @escaping () -> Void,
        onNavigateToMiniGame: @escaping () -> Void
    ) {
        self._currentNumber = State(initialValue: currentNumber)
        self.onNavigateToStickers = onNavigateToStickers
        self.onNavigateToMiniGame = onNavigateToMiniGame
    }

    @State private var progress: CGFloat = 0
    @State private var particles: [SparkleParticle] = []
    @State private var resetToken: Int = 0
    @State private var resetStrokeToken: Int = 0
    @State private var guidancePulseToken: Int = 0
    @State private var showCelebration: Bool = false
    @State private var isFirstUnlock: Bool = false
    @State private var gentleBannerText: String?
    @State private var lastInteractionDate: Date = Date()
    @State private var idleMonitorTask: Task<Void, Never>?

    private var item: NumberItem {
        NumberItem.item(for: currentNumber)
    }

    var body: some View {
        ZStack {
            SensoryTheme.backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 14) {
                topNavigationBar

                GeometryReader { proxy in
                    let isWideLayout = proxy.size.width > proxy.size.height && proxy.size.width >= 760
                    if isWideLayout {
                        HStack(spacing: 22) {
                            sideQuantityColumn
                                .frame(width: min(360, proxy.size.width * 0.35))
                            tracingCanvasCard
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    } else {
                        VStack(spacing: 16) {
                            QuantityCountView(item: item, settings: store.settings)
                            tracingCanvasCard
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            if showCelebration {
                CelebrationOverlayView(
                    item: item,
                    isFirstUnlock: isFirstUnlock,
                    isAllStickersUnlocked: store.isMiniGameUnlocked,
                    calmSensoryMode: store.settings.calmSensoryMode,
                    onReplay: {
                        restartCurrentNumber()
                    },
                    onOpenStickers: {
                        showCelebration = false
                        onNavigateToStickers()
                    },
                    onNextNumber: {
                        advanceOrFinish()
                    }
                )
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            announceCurrentNumber()
            startIdleGuidanceMonitor()
        }
        .onDisappear {
            idleMonitorTask?.cancel()
            AudioManager.shared.stopSpeaking()
        }
    }

    // MARK: - 固定頂部控制列（按鈕位置固定不跳動）

    private var topNavigationBar: some View {
        HStack(spacing: 14) {
            if store.settings.requireParentalLockToExitTracing {
                ParentalLockButton(title: "回選單", systemImage: "house.fill") {
                    AudioManager.shared.playSoftTap(settings: store.settings)
                    dismiss()
                }
            } else {
                Button {
                    AudioManager.shared.playSoftTap(settings: store.settings)
                    dismiss()
                } label: {
                    Label("回選單", systemImage: "house.fill")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background(
                            Capsule()
                                .fill(SensoryTheme.cardSurface.opacity(0.95))
                                .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 2)
                        )
                }
            }

            // 中央固定標題與進度條
            VStack(spacing: 6) {
                HStack(spacing: 10) {
                    Text("數字 \(item.id)")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)

                    Text("・ \(item.chineseWord)\(item.measureWord)\(item.objectName)")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(SensoryTheme.secondaryInk)
                }

                ProgressView(value: Double(progress), total: 1.0)
                    .tint(item.accentColor)
                    .scaleEffect(x: 1, y: 1.8, anchor: .center)
                    .frame(maxWidth: 280)
            }
            .frame(maxWidth: .infinity)

            // 右側固定功能鍵：再聽一次、重畫這筆
            HStack(spacing: 10) {
                Button {
                    AudioManager.shared.playSoftTap(settings: store.settings)
                    announceCurrentNumber()
                } label: {
                    Label("唸給我聽", systemImage: "speaker.wave.2.fill")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(item.accentColor)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(
                            Capsule()
                                .fill(SensoryTheme.cardSurface)
                                .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                        )
                }

                Button {
                    AudioManager.shared.playSoftTap(settings: store.settings)
                    resetStrokeToken += 1
                    lastInteractionDate = Date()
                    showGentlePrompt("跟著亮亮的小點點畫畫看喔！")
                } label: {
                    Label("重畫這筆", systemImage: "arrow.uturn.backward")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(
                            Capsule()
                                .fill(SensoryTheme.cardSurface)
                                .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                        )
                }
            }
        }
    }

    // MARK: - iPad 左側具象數量與引導提示欄

    private var sideQuantityColumn: some View {
        VStack(spacing: 16) {
            QuantityCountView(item: item, settings: store.settings)

            // 溫和視覺文字引導卡（永遠正向，無紅字、無錯誤符號）
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(SensoryTheme.activePulseColor)
                        .frame(width: 14, height: 14)
                    Text("描寫小幫手")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)
                }

                Text(gentleBannerText ?? "把手指或 Apple Pencil 放在發光的橘色小點點上，沿著虛線箭頭慢慢畫喔！")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(SensoryTheme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: SensoryTheme.cornerRadiusMedium, style: .continuous)
                    .fill(SensoryTheme.cardSurface.opacity(0.92))
                    .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
            )

            Spacer(minLength: 0)

            // 固定底部的數字快速切換列（上一個／下一個）
            HStack(spacing: 12) {
                Button {
                    if currentNumber > 1 {
                        switchToNumber(currentNumber - 1)
                    }
                } label: {
                    Label("上一個", systemImage: "chevron.left")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(SensoryTheme.cardSurface)
                        )
                }
                .disabled(currentNumber <= 1)
                .opacity(currentNumber <= 1 ? 0.4 : 1.0)

                Button {
                    if currentNumber < 10 {
                        switchToNumber(currentNumber + 1)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("下一個")
                        Image(systemName: "chevron.right")
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(SensoryTheme.cardSurface)
                    )
                }
                .disabled(currentNumber >= 10)
                .opacity(currentNumber >= 10 ? 0.4 : 1.0)
            }
            .foregroundStyle(SensoryTheme.primaryInk)
        }
    }

    // MARK: - 主描寫畫布卡片

    private var tracingCanvasCard: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(SensoryTheme.canvasSurface)
                .shadow(color: Color.black.opacity(0.07), radius: 16, x: 0, y: 6)
                .overlay(
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .stroke(item.accentColor.opacity(0.25), lineWidth: 3)
                )

            TracingCanvasView(
                number: currentNumber,
                forgivenessLevel: store.settings.forgivenessLevel,
                trailStyle: store.settings.trailStyle,
                calmSensoryMode: store.settings.calmSensoryMode,
                resetToken: resetToken,
                resetStrokeToken: resetStrokeToken,
                guidancePulseToken: guidancePulseToken,
                onSparklePoint: { point in
                    lastInteractionDate = Date()
                    spawnSparkles(at: point)
                    AudioManager.shared.playTracingSparkle(progress: progress, settings: store.settings)
                },
                onProgressChanged: { newProgress in
                    progress = newProgress
                },
                onStrokeCompleted: {
                    lastInteractionDate = Date()
                    AudioManager.shared.playStrokeComplete(settings: store.settings)
                    showGentlePrompt("做得很好！接著寫下一筆喔！")
                },
                onNumberCompleted: {
                    handleNumberCompleted()
                },
                onNeedsGentleGuidance: {
                    lastInteractionDate = Date()
                    showGentlePrompt("我們再試一次看看喔！跟著亮亮的小點點畫！")
                    AudioManager.shared.speakGentleEncouragement(settings: store.settings)
                }
            )
            .padding(16)

            ParticleOverlayView(particles: particles)
                .padding(16)
        }
    }

    // MARK: - 互動與回饋邏輯

    private func spawnSparkles(at point: CGPoint) {
        let now = Date().timeIntervalSinceReferenceDate
        let count = store.settings.calmSensoryMode ? 1 : 3
        let palette = SensoryTheme.rainbowHexPalette

        for _ in 0..<count {
            let angle = Double.random(in: 0..<(Double.pi * 2))
            let speed = Double.random(in: 18...56)
            let particle = SparkleParticle(
                position: CGPoint(
                    x: point.x + CGFloat.random(in: -8...8),
                    y: point.y + CGFloat.random(in: -8...8)
                ),
                velocity: CGVector(
                    dx: cos(angle) * speed,
                    dy: store.settings.trailStyle == .gentleBubbles ? -abs(sin(angle) * speed) - 18 : sin(angle) * speed
                ),
                size: CGFloat.random(in: 6...13),
                colorHex: palette.randomElement() ?? "#FFA952",
                createdAt: now,
                lifetime: Double.random(in: 0.45...0.85),
                rotation: Double.random(in: 0...Double.pi),
                kind: store.settings.trailStyle
            )
            particles.append(particle)
        }

        // 定期清理已消散的粒子以確保高幀率流暢度
        if particles.count > 90 {
            particles.removeAll { now - $0.createdAt > $0.lifetime }
        }
    }

    private func handleNumberCompleted() {
        // 音效與語音即時觸發（< 0.1 秒），並保留約 0.16 秒讓小朋友看清楚最後一筆畫到終點的成果（整體仍在 0.5 秒內）
        isFirstUnlock = store.markNumberCompleted(currentNumber)
        AudioManager.shared.playCelebrationChime(settings: store.settings)
        AudioManager.shared.speak(item.spokenCompletion, settings: store.settings, interrupt: true)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(160))
            withAnimation(.easeOut(duration: 0.22)) {
                showCelebration = true
            }
        }
    }

    private func restartCurrentNumber() {
        withAnimation(.easeOut(duration: 0.2)) {
            showCelebration = false
        }
        particles.removeAll()
        progress = 0
        gentleBannerText = nil
        resetToken += 1
        lastInteractionDate = Date()
        announceCurrentNumber()
    }

    private func switchToNumber(_ next: Int) {
        AudioManager.shared.playSoftTap(settings: store.settings)
        withAnimation(.easeOut(duration: 0.2)) {
            showCelebration = false
        }
        particles.removeAll()
        progress = 0
        gentleBannerText = nil
        currentNumber = next
        resetToken += 1
        lastInteractionDate = Date()
        announceCurrentNumber()
    }

    private func advanceOrFinish() {
        if currentNumber < 10 {
            switchToNumber(currentNumber + 1)
        } else if store.isMiniGameUnlocked {
            showCelebration = false
            onNavigateToMiniGame()
        } else {
            showCelebration = false
            dismiss()
        }
    }

    private func announceCurrentNumber() {
        AudioManager.shared.speak("\(item.spokenIntro)，跟著發光的小點點慢慢畫到綠色終點喔！", settings: store.settings)
    }

    private func showGentlePrompt(_ message: String) {
        gentleBannerText = message
    }

    /// 停滯無挫折溫和提醒：若超過 11 秒沒有操作且尚未完成，輕柔亮起脈動光環與鼓勵語音
    private func startIdleGuidanceMonitor() {
        idleMonitorTask?.cancel()
        idleMonitorTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                guard !showCelebration else { continue }
                let idleSeconds = Date().timeIntervalSince(lastInteractionDate)
                if idleSeconds >= 11.0 {
                    lastInteractionDate = Date()
                    guidancePulseToken += 1
                    showGentlePrompt("我們再試一次看看喔！從發光的小點點開始！")
                    AudioManager.shared.speakGentleEncouragement(settings: store.settings)
                }
            }
        }
    }
}
