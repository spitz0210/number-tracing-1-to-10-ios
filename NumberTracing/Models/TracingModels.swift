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

/// 磁吸容錯等級，適應不同精細動作發展程度
enum ForgivenessLevel: String, CaseIterable, Identifiable, Codable, Sendable {
    case standard = "standard"
    case extraGentle = "extraGentle"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .standard: return "標準引導"
        case .extraGentle: return "高容錯磁吸"
        }
    }

    /// 相對於畫布短邊的磁吸半徑比例
    var normalizedSnapRadius: CGFloat {
        switch self {
        case .standard: return 0.14
        case .extraGentle: return 0.19
        }
    }

    /// 觸控點向中心軌跡吸附的強度（0...1）
    var magneticStrength: CGFloat {
        switch self {
        case .standard: return 0.72
        case .extraGentle: return 0.88
        }
    }

    /// 達成該比例時自動柔和補齊至筆畫終點，降低收尾挫折
    var autoCompleteThreshold: CGFloat {
        switch self {
        case .standard: return 0.91
        case .extraGentle: return 0.86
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
