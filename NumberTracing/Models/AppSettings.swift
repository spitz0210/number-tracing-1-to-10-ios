import Foundation

/// 家長控制與感官無障礙設定
struct AppSettings: Codable, Equatable, Sendable {
    /// 音效音量（0.0 ~ 1.0），預設柔和音量避免驚嚇
    var soundVolume: Float = 0.7
    /// 語音朗讀速率（AVSpeechUtterance 範圍約 0.30 ~ 0.55）
    var speechRate: Float = 0.42
    /// 是否開啟語音提示
    var voiceEnabled: Bool = true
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
}
