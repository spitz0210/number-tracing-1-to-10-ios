import Foundation

/// 語音語氣分類（用於系統語音降級時的音高與語速微調）
enum VoiceMood: Sendable {
    case cheerful
    case warm
    case gentle
}

/// 應用程式內所有具名語音片段，對應 NumberTracing/Resources/Voices 內的高音質台灣國語＋活潑英文人聲檔
enum VoiceClip: Equatable, Hashable, Sendable {
    case preview
    case enPreview
    case count(Int)
    case numberIntro(Int)
    case tracingPrompt(Int)
    case countTotal(Int)
    case countLastWithTotal(Int)
    case stickerUnlocked(Int)
    case stickerLocked(Int)
    case practiceOutline(Int)
    case practiceFreehand(Int)
    case encourage(Int)
    case strokePraise(Int)
    case enTracingNumber(Int)
    case enTracingGeneral(Int)
    case enGrandPraise(Int)
    case enQuickPraise(Int)
    case enRoundComplete(Int)
    case enTryWhitePaper

    /// 對應音檔鍵值（完整檔名為 `<pack>_<clipKey>.m4a`）
    var clipKey: String {
        switch self {
        case .preview:
            return "preview"
        case .enPreview:
            return "en_preview"
        case .count(let n):
            return "count_\(Self.clampedNumber(n))"
        case .numberIntro(let n):
            return "intro_\(Self.clampedNumber(n))"
        case .tracingPrompt(let n):
            return "trace_\(Self.clampedNumber(n))"
        case .countTotal(let n):
            return "total_\(Self.clampedNumber(n))"
        case .countLastWithTotal(let n):
            return "count_total_\(Self.clampedNumber(n))"
        case .stickerUnlocked(let n):
            return "sticker_unlocked_\(Self.clampedNumber(n))"
        case .stickerLocked(let n):
            return "sticker_locked_\(Self.clampedNumber(n))"
        case .practiceOutline(let n):
            return "practice_outline_\(Self.clampedNumber(n))"
        case .practiceFreehand(let n):
            return "practice_freehand_\(Self.clampedNumber(n))"
        case .encourage(let idx):
            return "encourage_\(max(1, min(4, idx)))"
        case .strokePraise(let idx):
            return "stroke_good_\(max(1, min(2, idx)))"
        case .enTracingNumber(let n):
            return "en_tracing_num_\(Self.clampedNumber(n))"
        case .enTracingGeneral(let idx):
            return "en_tracing_gen_\(max(1, min(6, idx)))"
        case .enGrandPraise(let idx):
            return "en_grand_\(max(1, min(5, idx)))"
        case .enQuickPraise(let idx):
            return "en_quick_\(max(1, min(10, idx)))"
        case .enRoundComplete(let round):
            return "en_round_\(max(1, min(9, round)))"
        case .enTryWhitePaper:
            return "en_try_white_paper"
        }
    }

    var isEnglish: Bool {
        switch self {
        case .enPreview, .enTracingNumber, .enTracingGeneral,
             .enGrandPraise, .enQuickPraise, .enRoundComplete, .enTryWhitePaper:
            return true
        default:
            return false
        }
    }

    var mood: VoiceMood {
        switch self {
        case .preview, .enPreview, .countTotal, .countLastWithTotal,
             .stickerUnlocked, .strokePraise,
             .enTracingNumber, .enTracingGeneral, .enGrandPraise,
             .enQuickPraise, .enRoundComplete, .enTryWhitePaper:
            return .cheerful
        case .count, .numberIntro, .tracingPrompt, .practiceOutline, .practiceFreehand:
            return .warm
        case .stickerLocked, .encourage:
            return .gentle
        }
    }

    /// 切換至系統內建語音或找不到音檔時的朗讀備援文字
    var fallbackText: String {
        switch self {
        case .preview:
            return "哈囉小朋友！我們一起來寫數字一到十喔！"
        case .enPreview:
            return "Awesome job! High five, superstar!"
        case .count(let n):
            let item = NumberItem.item(for: Self.clampedNumber(n))
            return "\(item.chineseWord)！"
        case .numberIntro(let n):
            return NumberItem.item(for: Self.clampedNumber(n)).spokenIntro
        case .tracingPrompt(let n):
            let item = NumberItem.item(for: Self.clampedNumber(n))
            return "\(item.spokenIntro)，跟著發光的小點點慢慢畫到綠色終點喔！"
        case .countTotal(let n):
            return NumberItem.item(for: Self.clampedNumber(n)).spokenTotalPhrase
        case .countLastWithTotal(let n):
            let item = NumberItem.item(for: Self.clampedNumber(n))
            return "\(item.chineseWord)！\(item.spokenTotalPhrase)"
        case .stickerUnlocked(let n):
            let item = NumberItem.item(for: Self.clampedNumber(n))
            return "數字\(item.chineseWord)的\(item.stickerTitle)！\(item.stickerMessage)"
        case .stickerLocked(let n):
            let item = NumberItem.item(for: Self.clampedNumber(n))
            return "寫完數字\(item.chineseWord)，就可以拿到\(item.stickerTitle)貼紙喔！"
        case .practiceOutline(let n):
            let item = NumberItem.item(for: Self.clampedNumber(n))
            return "練習寫數字\(item.chineseWord)！照著底下淡淡的輪廓慢慢寫喔！"
        case .practiceFreehand(let n):
            let item = NumberItem.item(for: Self.clampedNumber(n))
            return "練習寫數字\(item.chineseWord)！在白紙上自己寫寫看喔！"
        case .encourage(let idx):
            let prompts = [
                "沒關係喔，我們再試一次看看！",
                "跟著亮亮的小點點，慢慢畫到終點喔！",
                "加油加油！從發光的小點點開始畫喔！",
                "你做得很好喔，輕輕跟著星星畫畫看！"
            ]
            return prompts[max(0, min(prompts.count - 1, idx - 1))]
        case .strokePraise(let idx):
            return idx <= 1 ? "做得很好！再寫下一筆喔！" : "好棒喔！接著畫下一筆！"
        case .enTracingNumber(let n):
            let item = NumberItem.item(for: Self.clampedNumber(n))
            return "Awesome job! You wrote number \(item.englishWord)!"
        case .enTracingGeneral(let idx):
            let prompts = [
                "Way to go! You are a superstar!",
                "Wonderful writing! I am so proud of you!",
                "Fantastic! High five, little artist!",
                "Bravo! You did an awesome job!",
                "Yay! You are getting better and better!",
                "You nailed it! Keep up the great work!"
            ]
            return prompts[max(0, min(prompts.count - 1, idx - 1))]
        case .enGrandPraise(let idx):
            let prompts = [
                "Hooray! You finished all ten times! You are a writing champion!",
                "Unbelievable! Ten out of ten! High five, superstar!",
                "Awesome job! You practiced ten times! So proud of you!",
                "Bravo! Ten out of ten! What a fantastic writer you are!",
                "Amazing! You did every single one! Way to go!"
            ]
            return prompts[max(0, min(prompts.count - 1, idx - 1))]
        case .enQuickPraise(let idx):
            let prompts = [
                "Nice job!", "Awesome!", "Great writing!", "You rock!", "Wonderful!",
                "Fantastic!", "Superstar!", "Way to go!", "Well done!", "Amazing!"
            ]
            return prompts[max(0, min(prompts.count - 1, idx - 1))]
        case .enRoundComplete(let round):
            let words = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
            let word = words[max(0, min(words.count - 1, round - 1))]
            return "Round \(word) complete!"
        case .enTryWhitePaper:
            return "Now try writing it on the white paper!"
        }
    }

    /// 供單元測試驗證完整語音包資源的所有片段清單（每套共 139 個片段）
    static var allClips: [VoiceClip] {
        var clips: [VoiceClip] = [
            .preview,
            .enPreview,
            .encourage(1), .encourage(2), .encourage(3), .encourage(4),
            .strokePraise(1), .strokePraise(2),
            .enTryWhitePaper
        ]
        for n in 1...10 {
            clips.append(contentsOf: [
                .count(n),
                .numberIntro(n),
                .tracingPrompt(n),
                .countTotal(n),
                .countLastWithTotal(n),
                .stickerUnlocked(n),
                .stickerLocked(n),
                .practiceOutline(n),
                .practiceFreehand(n),
                .enTracingNumber(n)
            ])
        }
        for i in 1...6 { clips.append(.enTracingGeneral(i)) }
        for i in 1...5 { clips.append(.enGrandPraise(i)) }
        for i in 1...10 { clips.append(.enQuickPraise(i)) }
        for r in 1...9 { clips.append(.enRoundComplete(r)) }
        return clips
    }

    private static func clampedNumber(_ n: Int) -> Int {
        max(1, min(10, n))
    }
}
