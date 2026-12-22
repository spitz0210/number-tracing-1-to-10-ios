import SwiftUI

/// 單一數字（1 到 10）的主題資料、具象物品、貼紙獎勵與英文語音設定
struct NumberItem: Identifiable, Hashable, Sendable {
    let id: Int
    let chineseWord: String
    let englishWord: String
    let measureWord: String
    let objectName: String
    let englishObjectPhrase: String
    let emoji: String
    let stickerTitle: String
    let englishStickerTitle: String
    let stickerEmoji: String
    let stickerMessage: String
    let englishStickerCheer: String
    let accentHex: String
    let softBackgroundHex: String

    /// 對應 Assets.xcassets 內的吉卜力水彩單位插畫名稱
    var illustrationAssetName: String {
        switch id {
        case 1: return "unit_1_bear"
        case 2: return "unit_2_apple"
        case 3: return "unit_3_bunny"
        case 4: return "unit_4_car"
        case 5: return "unit_5_star"
        case 6: return "unit_6_dino"
        case 7: return "unit_7_butterfly"
        case 8: return "unit_8_fish"
        case 9: return "unit_9_strawberry"
        case 10: return "unit_10_spaceship"
        default: return "unit_1_bear"
        }
    }

    /// 台灣國語量詞讀法（2 搭配量詞時自然讀作「兩」）
    var taiwanQuantityWord: String {
        id == 2 ? "兩" : chineseWord
    }

    var spokenIntro: String {
        "數字\(chineseWord)，\(taiwanQuantityWord)\(measureWord)\(objectName)"
    }

    var spokenCompletion: String {
        "太棒了喔！你寫出數字\(chineseWord)了！獲得一張\(stickerTitle)貼紙！"
    }

    var spokenTotalPhrase: String {
        "一共有\(taiwanQuantityWord)\(measureWord)\(objectName)喔！"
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
            englishWord: "One",
            measureWord: "隻",
            objectName: "小熊",
            englishObjectPhrase: "one bear",
            emoji: "🐻",
            stickerTitle: "抱抱小熊",
            englishStickerTitle: "Cuddly Bear",
            stickerEmoji: "🧸",
            stickerMessage: "小熊拍拍手稱讚你！",
            englishStickerCheer: "The bear claps for you!",
            accentHex: "#4A90D9",
            softBackgroundHex: "#EAF4FF"
        ),
        NumberItem(
            id: 2,
            chineseWord: "二",
            englishWord: "Two",
            measureWord: "顆",
            objectName: "蘋果",
            englishObjectPhrase: "two apples",
            emoji: "🍎",
            stickerTitle: "甜美蘋果",
            englishStickerTitle: "Sweet Apple",
            stickerEmoji: "🍏",
            stickerMessage: "兩顆香甜的蘋果送給你！",
            englishStickerCheer: "Two yummy apples for you!",
            accentHex: "#E06D53",
            softBackgroundHex: "#FFF0EC"
        ),
        NumberItem(
            id: 3,
            chineseWord: "三",
            englishWord: "Three",
            measureWord: "隻",
            objectName: "小兔子",
            englishObjectPhrase: "three bunnies",
            emoji: "🐰",
            stickerTitle: "跳跳小兔",
            englishStickerTitle: "Happy Bunny",
            stickerEmoji: "🐇",
            stickerMessage: "三隻小兔子開心跳起來！",
            englishStickerCheer: "Three bunnies jump with joy!",
            accentHex: "#8C7AE6",
            softBackgroundHex: "#F2EEFF"
        ),
        NumberItem(
            id: 4,
            chineseWord: "四",
            englishWord: "Four",
            measureWord: "台",
            objectName: "小汽車",
            englishObjectPhrase: "four cars",
            emoji: "🚗",
            stickerTitle: "彩虹小車",
            englishStickerTitle: "Rainbow Car",
            stickerEmoji: "🚙",
            stickerMessage: "嘟嘟！四台小汽車出發囉！",
            englishStickerCheer: "Beep beep! Four cars are ready to go!",
            accentHex: "#2FA497",
            softBackgroundHex: "#E7F7F5"
        ),
        NumberItem(
            id: 5,
            chineseWord: "五",
            englishWord: "Five",
            measureWord: "顆",
            objectName: "小星星",
            englishObjectPhrase: "five stars",
            emoji: "⭐️",
            stickerTitle: "許願星星",
            englishStickerTitle: "Wishing Star",
            stickerEmoji: "🌟",
            stickerMessage: "五顆小星星閃閃發亮！",
            englishStickerCheer: "Five little stars are shining bright!",
            accentHex: "#D99B26",
            softBackgroundHex: "#FFF7E2"
        ),
        NumberItem(
            id: 6,
            chineseWord: "六",
            englishWord: "Six",
            measureWord: "隻",
            objectName: "小恐龍",
            englishObjectPhrase: "six dinosaurs",
            emoji: "🦕",
            stickerTitle: "微笑恐龍",
            englishStickerTitle: "Smiling Dinosaur",
            stickerEmoji: "🦖",
            stickerMessage: "六隻小恐龍一起為你加油！",
            englishStickerCheer: "Six dinosaurs are cheering for you!",
            accentHex: "#48A868",
            softBackgroundHex: "#EAF7EE"
        ),
        NumberItem(
            id: 7,
            chineseWord: "七",
            englishWord: "Seven",
            measureWord: "隻",
            objectName: "蝴蝶",
            englishObjectPhrase: "seven butterflies",
            emoji: "🦋",
            stickerTitle: "彩虹蝴蝶",
            englishStickerTitle: "Rainbow Butterfly",
            stickerEmoji: "🦋",
            stickerMessage: "七隻蝴蝶在空中輕輕飛舞！",
            englishStickerCheer: "Seven butterflies fly softly in the sky!",
            accentHex: "#5582D6",
            softBackgroundHex: "#ECF2FF"
        ),
        NumberItem(
            id: 8,
            chineseWord: "八",
            englishWord: "Eight",
            measureWord: "隻",
            objectName: "小魚",
            englishObjectPhrase: "eight fish",
            emoji: "🐠",
            stickerTitle: "海底小魚",
            englishStickerTitle: "Ocean Fish",
            stickerEmoji: "🐳",
            stickerMessage: "八隻小魚吐出開心泡泡！",
            englishStickerCheer: "Eight little fish blow happy bubbles!",
            accentHex: "#2F95B8",
            softBackgroundHex: "#E8F6FB"
        ),
        NumberItem(
            id: 9,
            chineseWord: "九",
            englishWord: "Nine",
            measureWord: "顆",
            objectName: "草莓",
            englishObjectPhrase: "nine strawberries",
            emoji: "🍓",
            stickerTitle: "草莓蛋糕",
            englishStickerTitle: "Strawberry Cake",
            stickerEmoji: "🍰",
            stickerMessage: "九顆紅通通的大草莓！",
            englishStickerCheer: "Nine sweet red strawberries!",
            accentHex: "#D96682",
            softBackgroundHex: "#FFF0F4"
        ),
        NumberItem(
            id: 10,
            chineseWord: "十",
            englishWord: "Ten",
            measureWord: "艘",
            objectName: "太空船",
            englishObjectPhrase: "ten spaceships",
            emoji: "🚀",
            stickerTitle: "探索太空船",
            englishStickerTitle: "Space Rocket",
            stickerEmoji: "🛸",
            stickerMessage: "十艘太空船一起飛向宇宙！",
            englishStickerCheer: "Ten spaceships zoom into space!",
            accentHex: "#5B6FD6",
            softBackgroundHex: "#EEF0FF"
        )
    ]

    static func item(for number: Int) -> NumberItem {
        all.first(where: { $0.id == number }) ?? all[0]
    }
}
