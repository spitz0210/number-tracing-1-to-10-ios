import SwiftUI
import UIKit

/// 運筆練習模式：可自由點選數字 1～10，每組共 10 次練習
/// - 第 1～2 次：白底 + 淡淡的數字輪廓供描寫
/// - 第 3～10 次（後 8 次）：單純白底自由手寫運筆練習
struct PracticeModeView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var selectedNumber: Int
    @State private var session: PracticeSessionState
    @State private var hasInk: Bool = false
    @State private var clearToken: Int = 0
    @State private var undoToken: Int = 0
    @State private var isPeekingOutline: Bool = false
    @State private var selectedInkIndex: Int = 0
    @State private var showTenRoundCelebration: Bool = false

    private struct InkOption: Identifiable {
        let id: Int
        let name: String
        let swiftUIColor: Color
        let uiColor: UIColor
    }

    private let inkOptions: [InkOption] = [
        InkOption(id: 0, name: "深藍筆", swiftUIColor: Color(hex: "#233345"), uiColor: UIColor(red: 0.14, green: 0.20, blue: 0.27, alpha: 1.0)),
        InkOption(id: 1, name: "天藍筆", swiftUIColor: Color(hex: "#3A82C9"), uiColor: UIColor(red: 0.23, green: 0.51, blue: 0.79, alpha: 1.0)),
        InkOption(id: 2, name: "草綠筆", swiftUIColor: Color(hex: "#3C9963"), uiColor: UIColor(red: 0.24, green: 0.60, blue: 0.39, alpha: 1.0)),
        InkOption(id: 3, name: "柔紫筆", swiftUIColor: Color(hex: "#7A68D6"), uiColor: UIColor(red: 0.48, green: 0.41, blue: 0.84, alpha: 1.0))
    ]

    init(initialNumber: Int = 1) {
        let clamped = max(1, min(10, initialNumber))
        self._selectedNumber = State(initialValue: clamped)
        self._session = State(initialValue: PracticeSessionState(currentRound: 1))
    }

    private var item: NumberItem {
        NumberItem.item(for: selectedNumber)
    }

    private var effectiveOutlineOpacity: CGFloat {
        if session.hasFaintOutline {
            return session.outlineOpacity
        }
        return isPeekingOutline ? 0.18 : 0.0
    }

    var body: some View {
        ZStack {
            SensoryTheme.backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 14) {
                topBar
                numberPickerStrip
                tenRoundProgressBar
                whitePaperCanvasArea
                bottomActionToolbar
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            if showTenRoundCelebration {
                tenRoundCompletionOverlay
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            loadSavedRound(for: selectedNumber)
            announceCurrentStage()
        }
        .onDisappear {
            AudioManager.shared.stopSpeaking()
        }
    }

    // MARK: - 頂部固定導覽列

    private var topBar: some View {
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

            VStack(spacing: 2) {
                Text("運筆練習模式・數字 \(selectedNumber)")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(SensoryTheme.primaryInk)

                Text(session.stagePrompt)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(session.hasFaintOutline ? item.accentColor : Color(hex: "#3C9963"))
            }
            .frame(maxWidth: .infinity)

            Button {
                AudioManager.shared.playSoftTap(settings: store.settings)
                announceCurrentStage()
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
        }
    }

    // MARK: - 1 至 10 固定數字選擇列

    private var numberPickerStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(1...10, id: \.self) { num in
                    let isSelected = (num == selectedNumber)
                    let numItem = NumberItem.item(for: num)
                    let doneSets = store.practiceCompletedSetCount(for: num)

                    Button {
                        selectNumber(num)
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Text("\(num)")
                                .font(.system(size: 24, weight: .heavy, design: .rounded))
                                .foregroundStyle(isSelected ? .white : SensoryTheme.primaryInk)
                                .frame(width: 58, height: 52)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(isSelected ? numItem.accentColor : SensoryTheme.cardSurface)
                                        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(
                                            isSelected ? numItem.accentColor : Color(hex: "#DCE6F2"),
                                            lineWidth: 2
                                        )
                                )

                            if doneSets > 0 {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color(hex: "#F2B705"))
                                    .padding(4)
                                    .background(Circle().fill(.white))
                                    .offset(x: 4, y: -4)
                            }
                        }
                    }
                    .buttonStyle(GentlePressButtonStyle())
                    .accessibilityLabel("練習數字 \(num)")
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 4)
        }
    }

    // MARK: - 10 次練習進度條（明確區分：前 2 次淡輪廓 + 後 8 次純白底）

    private var tenRoundProgressBar: some View {
        HStack(spacing: 8) {
            ForEach(1...PracticeSessionState.totalRounds, id: \.self) { round in
                let isDone = session.isAllCompleted || round < session.currentRound
                let isCurrent = !session.isAllCompleted && round == session.currentRound
                let isOutlineRound = round <= PracticeSessionState.outlineRounds

                VStack(spacing: 3) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(roundFillColor(isDone: isDone, isCurrent: isCurrent, isOutlineRound: isOutlineRound))
                            .frame(height: 32)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(
                                        isCurrent ? item.accentColor : Color.clear,
                                        lineWidth: 2.5
                                    )
                            )

                        if isDone {
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundStyle(.white)
                        } else {
                            Text("\(round)")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(isCurrent ? item.accentColor : SensoryTheme.secondaryInk)
                        }
                    }

                    Text(isOutlineRound ? "淡輪廓" : "白底")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(isCurrent ? SensoryTheme.primaryInk : SensoryTheme.secondaryInk.opacity(0.75))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(SensoryTheme.cardSurface.opacity(0.92))
                .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 2)
        )
    }

    private func roundFillColor(isDone: Bool, isCurrent: Bool, isOutlineRound: Bool) -> Color {
        if isDone {
            return Color(hex: "#48A868")
        }
        if isCurrent {
            return item.softBackgroundColor
        }
        return isOutlineRound ? Color(hex: "#EAF2FB") : Color(hex: "#F5F7FA")
    }

    // MARK: - 純白底手寫畫布區域

    private var whitePaperCanvasArea: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.07), radius: 14, x: 0, y: 5)
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(
                            session.hasFaintOutline ? item.accentColor.opacity(0.28) : Color(hex: "#DCE6F2"),
                            lineWidth: 2.5
                        )
                )

            FreehandPracticeCanvasView(
                number: selectedNumber,
                outlineOpacity: effectiveOutlineOpacity,
                inkColor: inkOptions[selectedInkIndex].uiColor,
                clearToken: clearToken,
                undoToken: undoToken,
                onHasInkChanged: { newHasInk in
                    hasInk = newHasInk
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(4)

            // 左上角柔和階段小標籤（極簡不干擾白紙中央書寫區）
            HStack(spacing: 6) {
                Image(systemName: session.hasFaintOutline ? "doc.plaintext" : "pencil.tip")
                    .font(.system(size: 13, weight: .bold))
                Text(session.hasFaintOutline ? "淡輪廓描寫（第 \(session.currentRound)/2 次）" : "白底自由寫（第 \(session.currentRound - 2)/8 次）")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
            }
            .foregroundStyle(session.hasFaintOutline ? item.accentColor : SensoryTheme.secondaryInk)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(Color(hex: "#F6F9FC").opacity(0.92))
            )
            .padding(16)
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 固定底部控制列（筆色、復原、清空、偷看輪廓、完成進入下一次）

    private var bottomActionToolbar: some View {
        HStack(spacing: 12) {
            // 柔和筆色選擇
            HStack(spacing: 8) {
                ForEach(inkOptions) { option in
                    Button {
                        selectedInkIndex = option.id
                        AudioManager.shared.playSoftTap(settings: store.settings)
                    } label: {
                        Circle()
                            .fill(option.swiftUIColor)
                            .frame(width: 30, height: 30)
                            .overlay(
                                Circle()
                                    .stroke(.white, lineWidth: selectedInkIndex == option.id ? 3 : 0)
                            )
                            .overlay(
                                Circle()
                                    .stroke(option.swiftUIColor, lineWidth: selectedInkIndex == option.id ? 2 : 0)
                                    .padding(-3)
                            )
                    }
                    .accessibilityLabel(option.name)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                Capsule()
                    .fill(SensoryTheme.cardSurface)
                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
            )

            Button {
                AudioManager.shared.playSoftTap(settings: store.settings)
                undoToken += 1
            } label: {
                Label("上一筆", systemImage: "arrow.uturn.backward")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(SensoryTheme.primaryInk)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(SensoryTheme.cardSurface)
                    )
            }
            .disabled(!hasInk)
            .opacity(hasInk ? 1.0 : 0.45)

            Button {
                AudioManager.shared.playSoftTap(settings: store.settings)
                clearToken += 1
            } label: {
                Label("重寫這張", systemImage: "eraser.fill")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(SensoryTheme.primaryInk)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(SensoryTheme.cardSurface)
                    )
            }
            .disabled(!hasInk)
            .opacity(hasInk ? 1.0 : 0.45)

            // 白底階段防挫折輔助：按住可暫時顯示淡淡輪廓，放開即恢復純白底
            if session.isPureWhiteFreehand {
                Label("按住偷看", systemImage: "eye")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(item.accentColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(isPeekingOutline ? item.softBackgroundColor : SensoryTheme.cardSurface)
                    )
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in
                                if !isPeekingOutline {
                                    isPeekingOutline = true
                                }
                            }
                            .onEnded { _ in
                                isPeekingOutline = false
                            }
                    )
            }

            Spacer(minLength: 4)

            // 完成這一次按鈕
            Button {
                completeCurrentPracticeRound()
            } label: {
                Label(
                    session.currentRound < PracticeSessionState.totalRounds
                        ? "寫好了！下一張 (\(session.currentRound)/10)"
                        : "完成第 10 次！",
                    systemImage: session.currentRound < PracticeSessionState.totalRounds
                        ? "checkmark.circle.fill"
                        : "star.circle.fill"
                )
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(hasInk ? Color(hex: "#48A868") : Color(hex: "#A8C3B2"))
                        .shadow(color: Color.black.opacity(hasInk ? 0.1 : 0), radius: 6, x: 0, y: 3)
                )
            }
            .disabled(!hasInk)
        }
    }

    // MARK: - 完成 10 次練習慶祝畫面

    private var tenRoundCompletionOverlay: some View {
        ZStack {
            Color(hex: "#1E2D3D")
                .opacity(0.32)
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Text("10 次運筆練習大成功！")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "#3C9963"))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color(hex: "#EAF7EE")))

                Text(item.stickerEmoji)
                    .font(.system(size: 80))

                VStack(spacing: 8) {
                    Text("數字 \(selectedNumber) 練完 10 次囉！")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)

                    Text("前 2 次描輪廓加上 8 次白底手寫，你越寫越穩了！")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(SensoryTheme.secondaryInk)
                        .multilineTextAlignment(.center)
                }

                HStack(spacing: 14) {
                    Button {
                        restartTenRounds()
                    } label: {
                        Label("再練 10 次", systemImage: "arrow.counterclockwise")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(SensoryTheme.primaryInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color(hex: "#EEF3F8"))
                            )
                    }

                    Button {
                        showTenRoundCelebration = false
                        let nextNum = selectedNumber < 10 ? selectedNumber + 1 : 1
                        selectNumber(nextNum)
                    } label: {
                        Label(
                            selectedNumber < 10 ? "練習數字 \(selectedNumber + 1)" : "回到數字 1",
                            systemImage: "arrow.right.circle.fill"
                        )
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(item.accentColor)
                        )
                    }
                }
            }
            .padding(28)
            .frame(maxWidth: 500)
            .background(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(SensoryTheme.cardSurface)
                    .shadow(color: Color.black.opacity(0.14), radius: 22, x: 0, y: 10)
            )
            .padding(24)
        }
    }

    // MARK: - 互動流程

    private func loadSavedRound(for number: Int) {
        let savedRound = store.practiceRound(for: number)
        session = PracticeSessionState(currentRound: savedRound, isAllCompleted: false)
    }

    private func selectNumber(_ number: Int) {
        AudioManager.shared.playSoftTap(settings: store.settings)
        selectedNumber = number
        isPeekingOutline = false
        showTenRoundCelebration = false
        loadSavedRound(for: number)
        clearToken += 1
        announceCurrentStage()
    }

    private func completeCurrentPracticeRound() {
        let finishedRound = session.currentRound
        let finishedAllTen = session.completeCurrentRound()

        if finishedAllTen {
            store.markPracticeSetCompleted(for: selectedNumber)
            AudioManager.shared.playCelebrationChime(settings: store.settings)
            AudioManager.shared.speak("Awesome job! You finished practicing number \(item.englishWord) ten times!", settings: store.settings)
            withAnimation(.easeOut(duration: 0.22)) {
                showTenRoundCelebration = true
            }
        } else {
            store.setPracticeRound(session.currentRound, for: selectedNumber)
            AudioManager.shared.playCountNote(step: finishedRound, settings: store.settings)
            clearToken += 1
            isPeekingOutline = false

            if session.currentRound == PracticeSessionState.outlineRounds + 1 {
                AudioManager.shared.speak("Great job! You traced it twice. Now write number \(item.englishWord) on the white paper!", settings: store.settings)
            } else {
                AudioManager.shared.speak("Awesome! Round \(finishedRound) done! Let's write number \(item.englishWord) again!", settings: store.settings)
            }
        }
    }

    private func restartTenRounds() {
        AudioManager.shared.playSoftTap(settings: store.settings)
        withAnimation(.easeOut(duration: 0.2)) {
            showTenRoundCelebration = false
        }
        session.reset()
        store.setPracticeRound(1, for: selectedNumber)
        isPeekingOutline = false
        clearToken += 1
        announceCurrentStage()
    }

    private func announceCurrentStage() {
        if session.hasFaintOutline {
            AudioManager.shared.speak("Practice number \(item.englishWord). Trace along the light outline slowly!", settings: store.settings)
        } else {
            AudioManager.shared.speak("Practice number \(item.englishWord). Write it on the white paper by yourself!", settings: store.settings)
        }
    }
}
