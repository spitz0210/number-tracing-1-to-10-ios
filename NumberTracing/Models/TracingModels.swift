import Foundation
import CoreGraphics

/// 描寫軌跡的視覺特效風格
enum TrailStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case rainbowMeteor = "rainbowMeteor"
    case twinklingStars = "twinklingStars"
    case gentleBubbles = "gentleBubbles"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .rainbowMeteor: return "彩虹流星"
        case .twinklingStars: return "閃亮星星"
        case .gentleBubbles: return "溫柔泡泡"
        }
    }

    var symbolName: String {
        switch self {
        case .rainbowMeteor: return "sparkles"
        case .twinklingStars: return "star.fill"
        case .gentleBubbles: return "bubble.left.and.bubble.right.fill"
        }
    }
}

/// 描寫進度判定的容錯等級，適應不同精細動作發展程度（無磁吸拉扯，完整呈現實際手寫筆跡）
enum ForgivenessLevel: String, CaseIterable, Identifiable, Codable, Sendable {
    case standard = "standard"
    case extraGentle = "extraGentle"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .standard: return "標準引導"
        case .extraGentle: return "高容錯判定"
        }
    }

    /// 相對於畫布短邊的軌道判定寬容半徑比例（僅用於進度判定，不會拉扯或吸附筆跡）
    var normalizedToleranceRadius: CGFloat {
        switch self {
        case .standard: return 0.14
        case .extraGentle: return 0.19
        }
    }

    /// 達成該比例且觸控到達終點附近時才算完成，避免最後一筆提早結束
    var completionThreshold: CGFloat {
        switch self {
        case .standard: return 0.98
        case .extraGentle: return 0.96
        }
    }

    /// 觸控必須實際畫到距離筆畫終點多近以內才觸發完成（正規化距離）
    var normalizedEndPointReachRadius: CGFloat {
        switch self {
        case .standard: return 0.06
        case .extraGentle: return 0.08
        }
    }
}

/// 即時粒子特效中的單一粒子
struct SparkleParticle: Identifiable, Sendable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGVector
    var size: CGFloat
    var colorHex: String
    var createdAt: TimeInterval
    var lifetime: TimeInterval
    var rotation: Double
    var kind: TrailStyle
}
