import SwiftUI

/// 家長安全長按鎖按鈕：需持續長按指定秒數才會觸發，防止幼童誤觸離開或進入設定
struct ParentalLockButton: View {
    let title: String
    let systemImage: String
    var holdDuration: TimeInterval = 2.0
    var tint: Color = SensoryTheme.secondaryInk
    let action: () -> Void

    @State private var isPressing = false
    @State private var progress: CGFloat = 0
    @State private var holdTask: Task<Void, Never>?
    @State private var showHint = false

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .stroke(tint.opacity(0.22), lineWidth: 3)
                    .frame(width: 30, height: 30)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        SensoryTheme.activePulseColor,
                        style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 30, height: 30)

                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(SensoryTheme.primaryInk)

                Text(showHint ? "請長按 2 秒" : "長按解鎖")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(showHint ? SensoryTheme.activePulseColor : SensoryTheme.secondaryInk)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(SensoryTheme.cardSurface.opacity(0.92))
                .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 2)
        )
        .scaleEffect(isPressing ? 0.96 : 1.0)
        .animation(.easeOut(duration: 0.15), value: isPressing)
        .contentShape(Capsule())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressing {
                        startHolding()
                    }
                }
                .onEnded { _ in
                    cancelHolding(showShortTapHint: progress < 1.0)
                }
        )
        .accessibilityLabel("\(title)，需長按兩秒")
    }

    private func startHolding() {
        isPressing = true
        showHint = false
        progress = 0
        holdTask?.cancel()

        let startDate = Date()
        holdTask = Task { @MainActor in
            while !Task.isCancelled {
                let elapsed = Date().timeIntervalSince(startDate)
                let ratio = min(1.0, CGFloat(elapsed / max(holdDuration, 0.2)))
                progress = ratio

                if ratio >= 1.0 {
                    isPressing = false
                    progress = 0
                    action()
                    return
                }
                try? await Task.sleep(for: .milliseconds(25))
            }
        }
    }

    private func cancelHolding(showShortTapHint: Bool) {
        holdTask?.cancel()
        holdTask = nil
        isPressing = false
        withAnimation(.easeOut(duration: 0.2)) {
            progress = 0
        }
        if showShortTapHint {
            showHint = true
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.8))
                showHint = false
            }
        }
    }
}
