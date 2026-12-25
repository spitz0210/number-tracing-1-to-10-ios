import Foundation

/// 語音角色風格（內建兩套自然生動的台灣國語＋活潑英文人聲包，並保留系統高音質備援）
enum VoiceStyle: String, Codable, CaseIterable, Identifiable, Sendable {
    case livelySister = "hsiaochen"
    case gentleTeacher = "hsiaoyu"
    case systemVoice = "system"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .livelySister: return "活潑小臻姊姊（推薦）"
        case .gentleTeacher: return "溫柔小雨老師"
        case .systemVoice: return "系統內建語音"
        }
    }

    var shortDescription: String {
        switch self {
        case .livelySister: return "明亮活潑的台灣姊姊聲線，搭配超可愛童趣英文歡呼"
        case .gentleTeacher: return "輕柔溫暖的說故事老師聲線，搭配親切英文老師稱讚"
        case .systemVoice: return "自動優選 iOS 系統高音質台灣國語（美佳）與英文語音"
        }
    }

    var symbolName: String {
        switch self {
        case .livelySister: return "sparkles"
        case .gentleTeacher: return "heart.fill"
        case .systemVoice: return "waveform"
        }
    }

    /// 對應內建語音包資料夾名稱（系統語音為 nil）
    var packFolderName: String? {
        switch self {
        case .systemVoice: return nil
        default: return rawValue
        }
    }

    /// 所有內建神經網路人聲語音包
    static let bundledPacks: [VoiceStyle] = [.livelySister, .gentleTeacher]
}

/// 家長控制與感官無障礙設定
struct AppSettings: Codable, Equatable, Sendable {
    /// 音效音量（0.0 ~ 1.0），預設柔和音量避免驚嚇
    var soundVolume: Float = 0.7
    /// 語音朗讀速率（AVSpeechUtterance 基準約 0.30 ~ 0.52；內建人聲語音包會自動對應為保調自然倍速）
    var speechRate: Float = 0.42
    /// 是否開啟語音提示
    var voiceEnabled: Bool = true
    /// 語音角色風格（預設為活潑生動的台灣小臻姊姊＋童趣英文稱讚）
    var voiceStyle: VoiceStyle = .livelySister
    /// 是否開啟溫和音效
    var soundEffectsEnabled: Bool = true
    /// 描寫判定容錯程度
    var forgivenessLevel: ForgivenessLevel = .extraGentle
    /// 筆跡視覺特效風格
    var trailStyle: TrailStyle = .rainbowMeteor
    /// 練習畫面是否啟用家長長按鎖（預設關閉，所有操作頁面皆可直接按返回首頁）
    var requireParentalLockToExitTracing: Bool = false
    /// 低刺激舒緩模式（降低粒子數量與動畫幅度）
    var calmSensoryMode: Bool = false

    init(
        soundVolume: Float = 0.7,
        speechRate: Float = 0.42,
        voiceEnabled: Bool = true,
        voiceStyle: VoiceStyle = .livelySister,
        soundEffectsEnabled: Bool = true,
        forgivenessLevel: ForgivenessLevel = .extraGentle,
        trailStyle: TrailStyle = .rainbowMeteor,
        requireParentalLockToExitTracing: Bool = false,
        calmSensoryMode: Bool = false
    ) {
        self.soundVolume = soundVolume
        self.speechRate = speechRate
        self.voiceEnabled = voiceEnabled
        self.voiceStyle = voiceStyle
        self.soundEffectsEnabled = soundEffectsEnabled
        self.forgivenessLevel = forgivenessLevel
        self.trailStyle = trailStyle
        self.requireParentalLockToExitTracing = requireParentalLockToExitTracing
        self.calmSensoryMode = calmSensoryMode
    }

    private enum CodingKeys: String, CodingKey {
        case soundVolume
        case speechRate
        case voiceEnabled
        case voiceStyle
        case soundEffectsEnabled
        case forgivenessLevel
        case trailStyle
        case requireParentalLockToExitTracing
        case calmSensoryMode
    }

    /// 向下相容舊版 UserDefaults 設定（缺少新欄位時保留原有偏好並套用預設值）
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        soundVolume = try container.decodeIfPresent(Float.self, forKey: .soundVolume) ?? 0.7
        speechRate = try container.decodeIfPresent(Float.self, forKey: .speechRate) ?? 0.42
        voiceEnabled = try container.decodeIfPresent(Bool.self, forKey: .voiceEnabled) ?? true
        voiceStyle = try container.decodeIfPresent(VoiceStyle.self, forKey: .voiceStyle) ?? .livelySister
        soundEffectsEnabled = try container.decodeIfPresent(Bool.self, forKey: .soundEffectsEnabled) ?? true
        forgivenessLevel = try container.decodeIfPresent(ForgivenessLevel.self, forKey: .forgivenessLevel) ?? .extraGentle
        trailStyle = try container.decodeIfPresent(TrailStyle.self, forKey: .trailStyle) ?? .rainbowMeteor
        requireParentalLockToExitTracing = try container.decodeIfPresent(Bool.self, forKey: .requireParentalLockToExitTracing) ?? false
        calmSensoryMode = try container.decodeIfPresent(Bool.self, forKey: .calmSensoryMode) ?? false
    }
}
