import SwiftUI

/// 應用程式固定導覽路由
enum AppRoute: Hashable {
    case tracing(Int)
    case practiceMode(Int)
    case stickerBook
    case feedAnimalsGame
}

/// 根視圖與固定可預測的頁面切換容器（所有操作頁面皆支援一鍵返回首頁）
struct ContentView: View {
    @Environment(AppStore.self) private var store
    @State private var path: [AppRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            HomeView(
                onSelectNumber: { number in
                    path.append(.tracing(number))
                },
                onOpenPracticeMode: {
                    path.append(.practiceMode(1))
                },
                onOpenStickers: {
                    path.append(.stickerBook)
                },
                onOpenMiniGame: {
                    path.append(.feedAnimalsGame)
                }
            )
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .tracing(let number):
                    TracingView(
                        currentNumber: number,
                        onReturnHome: {
                            path.removeAll()
                        },
                        onNavigateToStickers: {
                            path = [.stickerBook]
                        },
                        onNavigateToMiniGame: {
                            path = [.feedAnimalsGame]
                        }
                    )

                case .practiceMode(let initialNumber):
                    PracticeModeView(
                        initialNumber: initialNumber,
                        onReturnHome: {
                            path.removeAll()
                        }
                    )

                case .stickerBook:
                    StickerBookView(
                        onReturnHome: {
                            path.removeAll()
                        },
                        onOpenMiniGame: {
                            path.append(.feedAnimalsGame)
                        },
                        onPracticeNumber: { number in
                            path = [.tracing(number)]
                        }
                    )

                case .feedAnimalsGame:
                    FeedAnimalsGameView(
                        onReturnHome: {
                            path.removeAll()
                        }
                    )
                }
            }
        }
        .preferredColorScheme(.light) // 保持溫暖明亮低干擾色調，不因系統深色模式突變造成焦慮
    }
}
