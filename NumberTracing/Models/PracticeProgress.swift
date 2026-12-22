import Foundation
import CoreGraphics

/// 運筆練習模式的進度邏輯：共 10 次（前 2 次淡輪廓描寫，後 8 次單純白底自由手寫）
struct PracticeSessionState: Equatable, Sendable {
    static let totalRounds: Int = 10
    static let outlineRounds: Int = 2

    /// 目前進行中的回合（1...10）；若已全部完成則為 10 且 isAllCompleted = true
    private(set) var currentRound: Int
    private(set) var isAllCompleted: Bool

    init(currentRound: Int = 1, isAllCompleted: Bool = false) {
        self.currentRound = max(1, min(Self.totalRounds, currentRound))
        self.isAllCompleted = isAllCompleted
    }

    /// 目前是否屬於前兩次（淡淡輪廓描寫階段）
    var hasFaintOutline: Bool {
        !isAllCompleted && currentRound <= Self.outlineRounds
    }

    /// 目前是否屬於後八次（純白底自由手寫階段）
    var isPureWhiteFreehand: Bool {
        !isAllCompleted && currentRound > Self.outlineRounds
    }

    /// 輪廓透明度：第 1 次柔和可見、第 2 次更淡、第 3～10 次為 0（純白底）
    var outlineOpacity: CGFloat {
        guard !isAllCompleted else { return 0 }
        switch currentRound {
        case 1: return 0.24
        case 2: return 0.14
        default: return 0.0
        }
    }

    /// 目前已完成次數（0...10）
    var completedCount: Int {
        isAllCompleted ? Self.totalRounds : max(0, currentRound - 1)
    }

    /// 溫和清晰的階段提示文字
    var stagePrompt: String {
        if isAllCompleted {
            return "太棒了！已經完成全部 10 次運筆練習！"
        }
        switch currentRound {
        case 1:
            return "第 1 / 10 次・照著底下淡淡的輪廓描寫"
        case 2:
            return "第 2 / 10 次・再描一次淡淡的輪廓"
        default:
            return "第 \(currentRound) / 10 次・白底自由手寫練習"
        }
    }

    /// 完成目前這一次並進入下一次；回傳是否剛完成全部 10 次
    @discardableResult
    mutating func completeCurrentRound() -> Bool {
        if isAllCompleted {
            return true
        }
        if currentRound >= Self.totalRounds {
            isAllCompleted = true
            return true
        } else {
            currentRound += 1
            return false
        }
    }

    /// 重新開始 10 次練習（回到第 1 次淡淡輪廓）
    mutating func reset() {
        currentRound = 1
        isAllCompleted = false
    }
}
