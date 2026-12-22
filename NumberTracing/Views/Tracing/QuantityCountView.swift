import SwiftUI

/// 數量對應視覺化元件：顯示對應數量的可愛具象物件，點擊或按「一起數數」可聽見清晰數數聲
struct QuantityCountView: View {
    let item: NumberItem
    let settings: AppSettings

    @State private var countedIndices: Set<Int> = []
    @State private var activeBounceIndex: Int?
    @State private var isAutoCounting = false
    @State private var autoCountTask: Task<Void, Never>?
    @State private var gentleFloat = false

    private let taiwanCountWords = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]

    private var columns: [GridItem] {
        let count: Int
        switch item.id {
        case 1: count = 1
        case 2: count = 2
        case 3: count = 3
        case 4: count = 2
        case 5...6: count = 3
        case 7...8: count = 4
        default: count = 5
        }
        return Array(repeating: GridItem(.flexible(), spacing: 10), count: count)
    }

    private var illustrationSize: CGFloat {
        switch item.id {
        case 1: return 132
        case 2: return 110
        case 3...4: return 92
        case 5...6: return 78
        default: return 66
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(item.id) \(item.measureWord)\(item.objectName)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)

                    Text("點一點小圖案，一起數數看！")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(SensoryTheme.secondaryInk)
                }

                Spacer()

                Button {
                    startAutoCount()
                } label: {
                    Label(isAutoCounting ? "數數中" : "一起數數", systemImage: "hand.tap.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(
                            Capsule()
                                .fill(item.accentColor)
                        )
                }
                .disabled(isAutoCounting)
            }

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(1...item.id, id: \.self) { index in
                    objectTile(index: index)
                }
            }
            .padding(.vertical, 6)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: SensoryTheme.cornerRadiusLarge, style: .continuous)
                .fill(SensoryTheme.cardSurface.opacity(0.95))
                .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: SensoryTheme.cornerRadiusLarge, style: .continuous)
                .stroke(item.accentColor.opacity(0.22), lineWidth: 2)
        )
        .onAppear {
            if !settings.calmSensoryMode {
                withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                    gentleFloat = true
                }
            }
        }
        .onChange(of: item.id) { _, _ in
            autoCountTask?.cancel()
            isAutoCounting = false
            countedIndices = []
            activeBounceIndex = nil
        }
        .onDisappear {
            autoCountTask?.cancel()
        }
    }

    private func objectTile(index: Int) -> some View {
        let isCounted = countedIndices.contains(index)
        let isBouncing = (activeBounceIndex == index)
        let floatOffset: CGFloat = (!settings.calmSensoryMode && gentleFloat)
            ? (index % 2 == 0 ? -3.5 : 3.5)
            : 0

        return Button {
            handleTapObject(index: index)
        } label: {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isCounted ? item.softBackgroundColor : Color(hex: "#F8FBFE"))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(
                                isCounted ? item.accentColor : Color(hex: "#DCE6F2"),
                                lineWidth: isCounted ? 2.5 : 1.5
                            )
                    )
                    .frame(minHeight: illustrationSize + 16)

                UnitIllustrationView(
                    assetName: item.illustrationAssetName,
                    fallbackEmoji: item.emoji,
                    size: illustrationSize
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(6)
                .offset(y: floatOffset)

                if isCounted {
                    Text("\(index)")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(item.accentColor))
                        .offset(x: 6, y: -6)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .scaleEffect(isBouncing ? 1.12 : 1.0)
            .animation(.spring(response: 0.32, dampingFraction: 0.6), value: isBouncing)
            .animation(.easeOut(duration: 0.2), value: isCounted)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("第 \(index) \(item.measureWord)\(item.objectName)")
    }

    private func handleTapObject(index: Int) {
        autoCountTask?.cancel()
        isAutoCounting = false

        countedIndices.insert(index)
        let countNow = countedIndices.count
        activeBounceIndex = index

        AudioManager.shared.playCountNote(step: countNow, settings: settings)
        let word = countNow < taiwanCountWords.count ? taiwanCountWords[countNow] : "\(countNow)"
        if countNow == item.id {
            AudioManager.shared.speak("\(word)！\(item.spokenTotalPhrase)", settings: settings)
        } else {
            AudioManager.shared.speak(word, settings: settings)
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(320))
            if activeBounceIndex == index {
                activeBounceIndex = nil
            }
        }
    }

    private func startAutoCount() {
        autoCountTask?.cancel()
        countedIndices = []
        isAutoCounting = true

        autoCountTask = Task { @MainActor in
            for idx in 1...item.id {
                guard !Task.isCancelled else { return }
                countedIndices.insert(idx)
                activeBounceIndex = idx
                AudioManager.shared.playCountNote(step: idx, settings: settings)
                let word = idx < taiwanCountWords.count ? taiwanCountWords[idx] : "\(idx)"
                AudioManager.shared.speak(word, settings: settings, interrupt: true)

                try? await Task.sleep(for: .milliseconds(720))
                if activeBounceIndex == idx {
                    activeBounceIndex = nil
                }
            }

            guard !Task.isCancelled else { return }
            AudioManager.shared.speak(item.spokenTotalPhrase, settings: settings)
            isAutoCounting = false
        }
    }
}
