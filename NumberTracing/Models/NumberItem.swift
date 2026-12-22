import SwiftUI

/// 單一數字（1 到 10）的主題資料、具象物品與貼紙獎勵設定
struct NumberItem: Identifiable, Hashable, Sendable {
    let id: Int
    let chineseWord: String
    let measureWord: String
    let objectName: String
    let emoji: String
    let stickerTitle: String
    let stickerEmoji: String
    let stickerMessage: String
    let accentHex: String
    let softBackgroundHex: String

    var spokenIntro: String {
        "\(chineseWord)，\(chineseWord)\(measureWord)\(objectName)"
    }

    var spokenCompletion: String {
        "太棒了！你寫出了數字\(chineseWord)！獲得\(stickerTitle)貼紙！"
    }

    var accentColor: Color {
        Color(hex: accentHex)
    }

    var softBackgroundColor: Color {
        Color(hex: softBackgroundHex)
    }

    static let all: [NumberItem] = [
        NumberItem(
            id: 1,
            chineseWord: "一",
            measureWord: "隻",
            objectName: "小熊",
            emoji: "🐻",
            stickerTitle: "抱抱小熊",
            stickerEmoji: "🧸",
            stickerMessage: "小熊拍拍手稱讚你！",
            accentHex: "#4A90D9",
            softBackgroundHex: "#EAF4FF"
        ),
        NumberItem(
            id: 2,
            chineseWord: "二",
            measureWord: "顆",
            objectName: "蘋果",
            emoji: "🍎",
            stickerTitle: "甜美蘋果",
            stickerEmoji: "🍏",
            stickerMessage: "兩顆香甜的蘋果送給你！",
            accentHex: "#E06D53",
            softBackgroundHex: "#FFF0EC"
        ),
        NumberItem(
            id: 3,
            chineseWord: "三",
            measureWord: "隻",
            objectName: "小兔子",
            emoji: "🐰",
            stickerTitle: "跳跳小兔",
            stickerEmoji: "🐇",
            stickerMessage: "三隻小兔子開心跳起來！",
            accentHex: "#8C7AE6",
            softBackgroundHex: "#F2EEFF"
        ),
        NumberItem(
            id: 4,
            chineseWord: "四",
            measureWord: "台",
            objectName: "小汽車",
            emoji: "🚗",
            stickerTitle: "彩虹小車",
            stickerEmoji: "🚙",
            stickerMessage: "嘟嘟！四台小汽車出發囉！",
            accentHex: "#2FA497",
            softBackgroundHex: "#E7F7F5"
        ),
        NumberItem(
            id: 5,
            chineseWord: "五",
            measureWord: "顆",
            objectName: "小星星",
            emoji: "⭐️",
            stickerTitle: "許願星星",
            stickerEmoji: "🌟",
            stickerMessage: "五顆小星星閃閃發亮！",
            accentHex: "#D99B26",
            softBackgroundHex: "#FFF7E2"
        ),
        NumberItem(
            id: 6,
            chineseWord: "六",
            measureWord: "隻",
            objectName: "小恐龍",
            emoji: "🦕",
            stickerTitle: "微笑恐龍",
            stickerEmoji: "🦖",
            stickerMessage: "六隻小恐龍一起為你加油！",
            accentHex: "#48A868",
            softBackgroundHex: "#EAF7EE"
        ),
        NumberItem(
            id: 7,
            chineseWord: "七",
            measureWord: "隻",
            objectName: "蝴蝶",
            emoji: "🦋",
            stickerTitle: "彩虹蝴蝶",
            stickerEmoji: "🦋",
            stickerMessage: "七隻蝴蝶在空中輕輕飛舞！",
            accentHex: "#5582D6",
            softBackgroundHex: "#ECF2FF"
        ),
        NumberItem(
            id: 8,
            chineseWord: "八",
            measureWord: "隻",
            objectName: "小魚",
            emoji: "🐠",
            stickerTitle: "海底小魚",
            stickerEmoji: "🐳",
            stickerMessage: "八隻小魚吐出開心泡泡！",
            accentHex: "#2F95B8",
            softBackgroundHex: "#E8F6FB"
        ),
        NumberItem(
            id: 9,
            chineseWord: "九",
            measureWord: "顆",
            objectName: "草莓",
            emoji: "🍓",
            stickerTitle: "草莓蛋糕",
            stickerEmoji: "🍰",
            stickerMessage: "九顆紅通通的大草莓！",
            accentHex: "#D96682",
            softBackgroundHex: "#FFF0F4"
        ),
        NumberItem(
            id: 10,
            chineseWord: "十",
            measureWord: "艘",
            objectName: "太空船",
            emoji: "🚀",
            stickerTitle: "探索太空船",
            stickerEmoji: "🛸",
            stickerMessage: "十艘太空船一起飛向宇宙！",
            accentHex: "#5B6FD6",
            softBackgroundHex: "#EEF0FF"
        )
    ]

    static func item(for number: Int) -> NumberItem {
        all.first(where: { $0.id == number }) ?? all[0]
    }
}
