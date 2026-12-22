import SwiftUI

/// 集滿 10 張貼紙解鎖的溫和互動小遊戲：請小動物吃水果（吉卜力風格大插畫、無時間壓力、隨時可返回首頁）
struct FeedAnimalsGameView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let onReturnHome: () -> Void

    struct AnimalFriend: Identifiable, Equatable {
        let id: String
        let name: String
        let assetName: String
        let emoji: String
        let happyQuote: String
        let colorHex: String
    }

    struct FruitTreat: Identifiable {
        let id: String
        let name: String
        let spokenName: String
        let measurePhrase: String
        let assetName: String
        let emoji: String
    }

    private let animals: [AnimalFriend] = [
        AnimalFriend(
            id: "bear",
            name: "抱抱小熊",
            assetName: "unit_1_bear",
            emoji: "🐻",
            happyQuote: "甜甜的水果好好吃喔！謝謝你！",
            colorHex: "#D98A4E"
        ),
        AnimalFriend(
            id: "bunny",
            name: "跳跳小兔",
            assetName: "unit_3_bunny",
            emoji: "🐰",
            happyQuote: "卡滋卡滋！水果好香甜，小兔子好開心！",
            colorHex: "#8C7AE6"
        ),
        AnimalFriend(
            id: "dino",
            name: "微笑恐龍",
            assetName: "unit_6_dino",
            emoji: "🦕",
            happyQuote: "大口吃水果！健康又好吃，你真棒！",
            colorHex: "#48A868"
        )
    ]

    private let fruits: [FruitTreat] = [
        FruitTreat(id: "apple", name: "紅蘋果", spokenName: "蘋果", measurePhrase: "一顆蘋果", assetName: "unit_2_apple", emoji: "🍎"),
        FruitTreat(id: "banana", name: "黃香蕉", spokenName: "香蕉", measurePhrase: "一根香蕉", assetName: "fruit_banana", emoji: "🍌"),
        FruitTreat(id: "strawberry", name: "大草莓", spokenName: "草莓", measurePhrase: "一顆草莓", assetName: "unit_9_strawberry", emoji: "🍓"),
        FruitTreat(id: "grapes", name: "紫葡萄", spokenName: "葡萄", measurePhrase: "一串葡萄", assetName: "fruit_grapes", emoji: "🍇")
    ]

    struct FloatingHeart: Identifiable {
        let id = UUID()
        let xOffset: CGFloat
        let yOffset: CGFloat
    }

    @State private var selectedAnimalIndex: Int = 0
    @State private var sessionFedCount: Int = 0
    @State private var animalHappyBounce: Bool = false
    @State private var floatingHearts: [FloatingHeart] = []
    @State private var draggedFruitId: String?
    @State private var dragOffset: CGSize = .zero
    @State private var statusText: String = "點一點或把水果拖給小動物吃喔！"

    private var activeAnimal: AnimalFriend {
        animals[selectedAnimalIndex]
    }

    var body: some View {
        ZStack {
            SensoryTheme.backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 18) {
                topBar

                // 選擇想請吃水果的小動物（固定 3 個按鈕）
                HStack(spacing: 14) {
                    ForEach(Array(animals.enumerated()), id: \.element.id) { index, friend in
                        Button {
                            selectedAnimalIndex = index
                            AudioManager.shared.playSoftTap(settings: store.settings)
                            AudioManager.shared.speak("換請\(friend.name)吃水果囉！", settings: store.settings)
                            statusText = "\(friend.name)張開嘴巴等你請牠吃水果喔！"
                        } label: {
                            HStack(spacing: 8) {
                                UnitIllustrationView(
                                    assetName: friend.assetName,
                                    fallbackEmoji: friend.emoji,
                                    size: 40,
                                    showSoftShadow: false
                                )
                                Text(friend.name)
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(selectedAnimalIndex == index ? .white : SensoryTheme.primaryInk)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(selectedAnimalIndex == index ? Color(hex: friend.colorHex) : SensoryTheme.cardSurface)
                                    .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                            )
                        }
                    }
                }

                // 中央小動物互動舞台（大尺寸吉卜力插畫）
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(hex: activeAnimal.colorHex).opacity(0.16))
                            .frame(width: 240, height: 240)
                            .overlay(
                                Circle()
                                    .stroke(Color(hex: activeAnimal.colorHex).opacity(0.4), lineWidth: 4)
                            )

                        UnitIllustrationView(
                            assetName: activeAnimal.assetName,
                            fallbackEmoji: activeAnimal.emoji,
                            size: 184
                        )
                        .scaleEffect(animalHappyBounce ? 1.14 : 1.0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: animalHappyBounce)

                        ForEach(floatingHearts) { heart in
                            Text("💛")
                                .font(.system(size: 34))
                                .offset(x: heart.xOffset, y: heart.yOffset)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }

                    Text(statusText)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(SensoryTheme.primaryInk)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)

                    Text("今天已經請吃了 \(sessionFedCount) 份水果（總共 \(store.totalFruitsFed) 份）")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(SensoryTheme.secondaryInk)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .fill(SensoryTheme.cardSurface.opacity(0.95))
                        .shadow(color: Color.black.opacity(0.06), radius: 14, x: 0, y: 6)
                )

                // 水果餐盤（大尺寸吉卜力水果插畫，支援點擊或往上拖曳）
                VStack(spacing: 10) {
                    Text("點一下或向上拖曳水果，請\(activeAnimal.name)吃喔！")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(SensoryTheme.secondaryInk)

                    HStack(spacing: 16) {
                        ForEach(fruits) { fruit in
                            fruitCard(fruit: fruit)
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(Color(hex: "#F2FAF3"))
                        .overlay(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .stroke(Color(hex: "#A8DAB5"), lineWidth: 2)
                        )
                )
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            AudioManager.shared.speak("歡迎來到請小動物吃水果！點一點或把水果拿給\(activeAnimal.name)吃喔！", settings: store.settings)
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                AudioManager.shared.playSoftTap(settings: store.settings)
                onReturnHome()
            } label: {
                Label("返回首頁", systemImage: "house.fill")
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

            Text("🍎 請小動物吃水果")
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(SensoryTheme.primaryInk)

            Spacer()

            Color.clear
                .frame(width: 112, height: 1)
        }
    }

    private func fruitCard(fruit: FruitTreat) -> some View {
        let isDragging = (draggedFruitId == fruit.id)

        return VStack(spacing: 6) {
            UnitIllustrationView(
                assetName: fruit.assetName,
                fallbackEmoji: fruit.emoji,
                size: 88
            )
            Text(fruit.name)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(SensoryTheme.primaryInk)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(SensoryTheme.cardSurface)
                .shadow(color: Color.black.opacity(isDragging ? 0.16 : 0.06), radius: isDragging ? 14 : 6, x: 0, y: 4)
        )
        .offset(isDragging ? dragOffset : .zero)
        .scaleEffect(isDragging ? 1.12 : 1.0)
        .zIndex(isDragging ? 10 : 1)
        .onTapGesture {
            feedAnimal(with: fruit)
        }
        .gesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in
                    if draggedFruitId != fruit.id {
                        draggedFruitId = fruit.id
                        AudioManager.shared.speak(fruit.spokenName, settings: store.settings)
                    }
                    dragOffset = value.translation
                }
                .onEnded { value in
                    let draggedUpEnough = value.translation.height < -65
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        draggedFruitId = nil
                        dragOffset = .zero
                    }
                    if draggedUpEnough {
                        feedAnimal(with: fruit)
                    }
                }
        )
    }

    private func feedAnimal(with fruit: FruitTreat) {
        sessionFedCount += 1
        store.totalFruitsFed += 1
        statusText = "請\(activeAnimal.name)吃了\(fruit.measurePhrase)！\(activeAnimal.happyQuote)"

        AudioManager.shared.playFruitMunch(settings: store.settings)
        AudioManager.shared.speak("\(fruit.spokenName)！請\(activeAnimal.name)吃\(fruit.measurePhrase)！\(activeAnimal.happyQuote)", settings: store.settings)

        animalHappyBounce = true
        let heart = FloatingHeart(
            xOffset: CGFloat.random(in: -70...70),
            yOffset: CGFloat.random(in: -115 ... -75)
        )
        withAnimation(.easeOut(duration: 0.2)) {
            floatingHearts.append(heart)
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(360))
            animalHappyBounce = false
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(.easeOut(duration: 0.25)) {
                floatingHearts.removeAll { $0.id == heart.id }
            }
        }
    }
}
