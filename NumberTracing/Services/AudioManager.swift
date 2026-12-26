import Foundation
import AVFoundation
import UIKit

/// 低延遲、無壓力的柔和音效與生動雙語人聲語音管理員
/// - 優先播放內建高音質台灣國語＋活潑英文神經網路人聲（活潑小臻姊姊／溫柔小雨老師）
/// - 支援無失真保調倍速微調、多片段無縫串接，並保留 iOS 高音質（Premium/Enhanced）系統語音備援
/// - 採用 AVAudioEngine 即時合成柔和木琴／鈴聲波形，確保 0.5 秒內即時正向回饋
@MainActor
final class AudioManager {
    static let shared = AudioManager()

    private let speechSynthesizer = AVSpeechSynthesizer()
    private let audioEngine = AVAudioEngine()
    private var playerNodes: [AVAudioPlayerNode] = []
    private var nextNodeIndex: Int = 0
    private let sampleRate: Double = 44100.0
    private var audioFormat: AVAudioFormat?
    private var isEngineConfigured = false

    private var voicePlayer: AVAudioPlayer?
    private var voiceDelegateProxy: VoicePlayerDelegateProxy?
    private var queuedClips: [VoiceClip] = []
    private var activeVoiceSettings: AppSettings = AppSettings()

    private var lastSparkleSoundTime: TimeInterval = 0
    private var lastGuidanceSpeechTime: TimeInterval = 0
    private var lastStrokePraiseTime: TimeInterval = 0
    private var encourageCounter: Int = 0
    private var strokePraiseCounter: Int = 0
    private var lastTracingPraiseIndex: Int = -1
    private var lastPracticePraiseIndex: Int = -1
    private var lastTenRoundPraiseIndex: Int = -1

    /// 柔和五聲音階頻率（C5, D5, E5, G5, A5, C6, D6, E6, G6, A6），永遠和諧不刺耳
    private let pentatonicFrequencies: [Double] = [
        523.25, 587.33, 659.25, 783.99, 880.00,
        1046.50, 1174.66, 1318.51, 1567.98, 1760.00
    ]

    private init() {
        configureAudioSession()
        configureEngineIfNeeded()
        voiceDelegateProxy = VoicePlayerDelegateProxy { [weak self] in
            Task { @MainActor in
                self?.playNextQueuedClip()
            }
        }
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // 模擬器或系統受限環境下保持靜默降級，不影響主功能
        }
    }

    private func configureEngineIfNeeded() {
        guard !isEngineConfigured else { return }
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else {
            return
        }
        audioFormat = format

        // 建立 4 個播放節點，支援和弦與連續數數音符平滑重疊
        for _ in 0..<4 {
            let node = AVAudioPlayerNode()
            audioEngine.attach(node)
            audioEngine.connect(node, to: audioEngine.mainMixerNode, format: format)
            playerNodes.append(node)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
            isEngineConfigured = true
        } catch {
            isEngineConfigured = false
        }
    }

    private func ensureEngineRunning() {
        if !isEngineConfigured {
            configureEngineIfNeeded()
        }
        if isEngineConfigured && !audioEngine.isRunning {
            try? audioEngine.start()
        }
    }

    // MARK: - 內建高音質神經網路雙語人聲播放

    /// 播放具名語音片段（台灣國語引導或活潑英文稱讚）
    func playVoice(_ clip: VoiceClip, settings: AppSettings, interrupt: Bool = true) {
        playVoiceSequence([clip], settings: settings, interrupt: interrupt)
    }

    /// 依序流暢串接播放多個語音片段
    func playVoiceSequence(_ clips: [VoiceClip], settings: AppSettings, interrupt: Bool = true) {
        guard settings.voiceEnabled, !clips.isEmpty else { return }

        if interrupt {
            stopSpeaking()
        }

        activeVoiceSettings = settings

        // 若使用者選擇系統語音，改以高音質 AVSpeechSynthesizer 依序朗讀
        if settings.voiceStyle == .systemVoice {
            for (index, clip) in clips.enumerated() {
                let shouldInterrupt = interrupt && index == 0
                if clip.isEnglish {
                    speakEnglish(clip.fallbackText, settings: settings, interrupt: shouldInterrupt)
                } else {
                    speak(clip.fallbackText, settings: settings, mood: clip.mood, interrupt: shouldInterrupt)
                }
            }
            return
        }

        if interrupt || (voicePlayer?.isPlaying != true && !speechSynthesizer.isSpeaking) {
            queuedClips = clips
            playNextQueuedClip()
        } else {
            queuedClips.append(contentsOf: clips)
        }
    }

    private func playNextQueuedClip() {
        guard !queuedClips.isEmpty else {
            voicePlayer = nil
            return
        }

        let nextClip = queuedClips.removeFirst()
        let settings = activeVoiceSettings

        guard let url = Self.voiceClipURL(for: nextClip, style: settings.voiceStyle) else {
            fallbackSpeak(clip: nextClip, settings: settings)
            playNextQueuedClip()
            return
        }

        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = voiceDelegateProxy
            let rate = Self.playbackRate(for: settings.speechRate)
            if abs(rate - 1.0) > 0.01 {
                player.enableRate = true
                player.rate = rate
            } else {
                player.enableRate = false
            }
            player.volume = max(0.15, min(1.0, settings.soundVolume))
            player.prepareToPlay()
            voicePlayer = player
            if !player.play() {
                fallbackSpeak(clip: nextClip, settings: settings)
            }
        } catch {
            fallbackSpeak(clip: nextClip, settings: settings)
        }
    }

    private func fallbackSpeak(clip: VoiceClip, settings: AppSettings) {
        if clip.isEnglish {
            speakEnglish(clip.fallbackText, settings: settings, interrupt: false)
        } else {
            speak(clip.fallbackText, settings: settings, mood: clip.mood, interrupt: false)
        }
    }

    /// 將設定頁的語音速度（0.30 ~ 0.52，預設 0.42）平滑映射為自然保調倍速（0.83x ~ 1.14x）
    nonisolated static func playbackRate(for speechRate: Float) -> Float {
        let mapped = 1.0 + (speechRate - 0.42) * 1.4
        return max(0.80, min(1.15, mapped))
    }

    /// 解析內建語音包音檔路徑（相容藍色資料夾參考與扁平資源結構）
    nonisolated static func voiceClipURL(
        for clip: VoiceClip,
        style: VoiceStyle,
        in bundle: Bundle = .main
    ) -> URL? {
        guard let folder = style.packFolderName else { return nil }
        let resourceName = "\(folder)_\(clip.clipKey)"

        if let url = bundle.url(forResource: resourceName, withExtension: "m4a", subdirectory: "Voices/\(folder)") {
            return url
        }
        if let url = bundle.url(forResource: resourceName, withExtension: "m4a", subdirectory: "Voices") {
            return url
        }
        return bundle.url(forResource: resourceName, withExtension: "m4a")
    }

    // MARK: - 語音提示（台灣國語腔調 zh-TW 備援與鼓勵）

    /// 以清晰、緩慢、溫和的台灣國語腔調朗讀任意文字（系統語音備援）
    func speak(
        _ text: String,
        settings: AppSettings,
        mood: VoiceMood = .warm,
        interrupt: Bool = true
    ) {
        guard settings.voiceEnabled else { return }

        if interrupt {
            stopSpeaking()
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = preferredTaiwanMandarinVoice()

        let baseRate = max(0.30, min(0.55, settings.speechRate))
        switch mood {
        case .cheerful:
            utterance.rate = min(0.55, baseRate + 0.025)
            utterance.pitchMultiplier = 1.15
        case .warm:
            utterance.rate = baseRate
            utterance.pitchMultiplier = 1.08
        case .gentle:
            utterance.rate = max(0.30, baseRate - 0.02)
            utterance.pitchMultiplier = 1.04
        }

        utterance.volume = max(0.15, min(1.0, settings.soundVolume))
        utterance.preUtteranceDelay = 0.01
        utterance.postUtteranceDelay = 0.04

        speechSynthesizer.speak(utterance)
    }

    /// 無挫折溫和台灣國語鼓勵（內建冷卻時間避免重複碎念造成焦慮）
    func speakGentleEncouragement(settings: AppSettings) {
        let now = Date().timeIntervalSinceReferenceDate
        guard now - lastGuidanceSpeechTime >= 4.5 else { return }
        lastGuidanceSpeechTime = now

        encourageCounter = (encourageCounter % 4) + 1
        playVoice(.encourage(encourageCounter), settings: settings, interrupt: true)
    }

    /// 多筆畫數字完成單筆時的輕快小鼓勵
    func playStrokePraise(settings: AppSettings) {
        let now = Date().timeIntervalSinceReferenceDate
        guard now - lastStrokePraiseTime >= 1.8 else { return }
        lastStrokePraiseTime = now

        strokePraiseCounter = (strokePraiseCounter % 2) + 1
        playVoice(.strokePraise(strokePraiseCounter), settings: settings, interrupt: true)
    }

    func stopSpeaking() {
        queuedClips.removeAll()
        if let player = voicePlayer, player.isPlaying {
            player.stop()
        }
        voicePlayer = nil

        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
    }

    /// 嚴格優先選用台灣國語（zh-TW）聲線，特別是 Apple 台灣國語代表聲線 Meijia（美佳）
    private func preferredTaiwanMandarinVoice() -> AVSpeechSynthesisVoice? {
        let twVoices = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language.lowercased() == "zh-tw"
        }

        let isMeijia: (AVSpeechSynthesisVoice) -> Bool = { voice in
            voice.identifier.localizedCaseInsensitiveContains("meijia")
                || voice.name.localizedCaseInsensitiveContains("meijia")
                || voice.name.contains("美佳")
        }

        if let premiumMeijia = twVoices.first(where: { $0.quality == .premium && isMeijia($0) }) {
            return premiumMeijia
        }
        if let premiumTW = twVoices.first(where: { $0.quality == .premium }) {
            return premiumTW
        }
        if let enhancedMeijia = twVoices.first(where: { $0.quality == .enhanced && isMeijia($0) }) {
            return enhancedMeijia
        }
        if let enhancedTW = twVoices.first(where: { $0.quality == .enhanced }) {
            return enhancedTW
        }
        if let standardMeijia = twVoices.first(where: isMeijia) {
            return standardMeijia
        }
        if let anyTW = twVoices.first {
            return anyTW
        }
        return AVSpeechSynthesisVoice(language: "zh-TW")
    }

    // MARK: - 寫完後多變的活潑英文正向稱讚（優先內建神經網路英文人聲，備援 en-US 高音質系統語音）

    /// 以溫暖有活力的英文語音朗讀稱讚句子（系統語音備援）
    func speakEnglish(_ text: String, settings: AppSettings, interrupt: Bool = true) {
        guard settings.voiceEnabled else { return }

        if interrupt {
            stopSpeaking()
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = preferredEnglishVoice()
        utterance.rate = max(0.32, min(0.54, settings.speechRate + 0.02))
        utterance.pitchMultiplier = 1.12
        utterance.volume = max(0.15, min(1.0, settings.soundVolume))
        utterance.preUtteranceDelay = 0.01
        utterance.postUtteranceDelay = 0.04

        speechSynthesizer.speak(utterance)
    }

    /// 描寫完成一個數字時，隨機輪換各種熱情的活潑英文稱讚（不連續重複同一句）
    func speakEnglishWritingPraise(for item: NumberItem, settings: AppSettings) {
        let candidates: [VoiceClip] = [
            .enTracingNumber(item.id),
            .enTracingGeneral(1),
            .enTracingGeneral(2),
            .enTracingGeneral(3),
            .enTracingGeneral(4),
            .enTracingGeneral(5),
            .enTracingGeneral(6)
        ]
        let idx = nextNonRepeatingIndex(count: candidates.count, previous: lastTracingPraiseIndex)
        lastTracingPraiseIndex = idx
        playVoice(candidates[idx], settings: settings, interrupt: true)
    }

    /// 運筆練習模式每寫完一次或完成 10 次時，以多變的活潑英文人聲稱讚鼓勵
    func speakEnglishPracticeRoundPraise(
        round: Int,
        isAllTenDone: Bool,
        item: NumberItem,
        settings: AppSettings
    ) {
        if isAllTenDone {
            let idx = nextNonRepeatingIndex(count: 5, previous: lastTenRoundPraiseIndex)
            lastTenRoundPraiseIndex = idx
            playVoice(.enGrandPraise(idx + 1), settings: settings, interrupt: true)
            return
        }

        let idx = nextNonRepeatingIndex(count: 10, previous: lastPracticePraiseIndex)
        lastPracticePraiseIndex = idx
        let quickClip = VoiceClip.enQuickPraise(idx + 1)

        if round == PracticeSessionState.outlineRounds {
            playVoiceSequence([quickClip, .enTryWhitePaper], settings: settings, interrupt: true)
        } else if (1...9).contains(round) {
            playVoiceSequence([quickClip, .enRoundComplete(round)], settings: settings, interrupt: true)
        } else {
            playVoice(quickClip, settings: settings, interrupt: true)
        }
    }

    private func nextNonRepeatingIndex(count: Int, previous: Int) -> Int {
        guard count > 1 else { return 0 }
        var candidate = Int.random(in: 0..<count)
        if candidate == previous {
            candidate = (candidate + 1) % count
        }
        return candidate
    }

    private func preferredEnglishVoice() -> AVSpeechSynthesisVoice? {
        let usVoices = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language.lowercased() == "en-us"
        }
        if let premium = usVoices.first(where: { $0.quality == .premium }) {
            return premium
        }
        if let enhanced = usVoices.first(where: { $0.quality == .enhanced }) {
            return enhanced
        }
        if let standardUS = AVSpeechSynthesisVoice(language: "en-US") {
            return standardUS
        }
        return AVSpeechSynthesisVoice(language: "en")
    }

    // MARK: - 溫和合成音效（無突發尖銳雜音）

    /// 輕柔點擊音
    func playSoftTap(settings: AppSettings) {
        guard settings.soundEffectsEnabled else { return }
        playSoftTone(frequency: 587.33, duration: 0.14, amplitude: 0.18 * settings.soundVolume)
        triggerLightHaptic()
    }

    /// 描寫前進時的微弱星光音（節流控制，避免聲音過密）
    func playTracingSparkle(progress: CGFloat, settings: AppSettings) {
        guard settings.soundEffectsEnabled else { return }
        let now = Date().timeIntervalSinceReferenceDate
        let minInterval: TimeInterval = settings.calmSensoryMode ? 0.35 : 0.22
        guard now - lastSparkleSoundTime >= minInterval else { return }
        lastSparkleSoundTime = now

        let idx = min(pentatonicFrequencies.count - 1, max(0, Int(progress * 5.0)))
        let freq = pentatonicFrequencies[idx]
        playSoftTone(frequency: freq, duration: 0.16, amplitude: 0.13 * settings.soundVolume)
    }

    /// 數數物件點擊音效（1 到 10 依序柔和上升）
    func playCountNote(step: Int, settings: AppSettings) {
        guard settings.soundEffectsEnabled else { return }
        let idx = max(0, min(pentatonicFrequencies.count - 1, step - 1))
        playSoftTone(frequency: pentatonicFrequencies[idx], duration: 0.28, amplitude: 0.24 * settings.soundVolume)
        triggerLightHaptic()
    }

    /// 單筆畫完成的清脆柔和雙音
    func playStrokeComplete(settings: AppSettings) {
        guard settings.soundEffectsEnabled else { return }
        let vol = 0.24 * settings.soundVolume
        playSoftTone(frequency: 659.25, duration: 0.22, amplitude: vol)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(90))
            self.playSoftTone(frequency: 880.00, duration: 0.30, amplitude: vol)
        }
        triggerSuccessHaptic()
    }

    /// 數字完成即時正向鼓勵和弦（< 0.1 秒內開始播放）
    func playCelebrationChime(settings: AppSettings) {
        guard settings.soundEffectsEnabled else { return }
        let notes: [Double] = [523.25, 659.25, 783.99, 1046.50]
        let vol = 0.26 * settings.soundVolume
        for (index, freq) in notes.enumerated() {
            let delayMs = index * 95
            Task { @MainActor in
                if delayMs > 0 {
                    try? await Task.sleep(for: .milliseconds(delayMs))
                }
                self.playSoftTone(frequency: freq, duration: 0.42, amplitude: vol)
            }
        }
        triggerSuccessHaptic()
    }

    private func playSoftTone(frequency: Double, duration: Double, amplitude: Float) {
        guard amplitude > 0.001 else { return }
        ensureEngineRunning()
        guard let format = audioFormat, !playerNodes.isEmpty else { return }

        let frameCount = AVAudioFrameCount(max(1, Int(sampleRate * duration)))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channelData = buffer.floatChannelData?[0] else {
            return
        }
        buffer.frameLength = frameCount

        let attackSamples = max(1.0, sampleRate * 0.015) // 15ms 柔和起音，杜絕爆音
        let twoPi = 2.0 * Double.pi

        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let attackEnv = min(1.0, Double(i) / attackSamples)
            let decayEnv = exp(-4.8 * (t / max(duration, 0.05)))
            let envelope = attackEnv * decayEnv

            // 主頻 + 柔和泛音，呈現溫暖木琴／風鈴質感
            let fundamental = sin(twoPi * frequency * t)
            let harmonic = 0.22 * sin(twoPi * frequency * 2.0 * t)
            channelData[i] = Float((fundamental + harmonic) * envelope) * amplitude
        }

        let node = playerNodes[nextNodeIndex % playerNodes.count]
        nextNodeIndex += 1
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying {
            node.play()
        }
    }

    // MARK: - 溫和觸覺回饋

    private func triggerLightHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .soft)
        generator.impactOccurred()
    }

    private func triggerSuccessHaptic() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
}

/// 負責在一段音檔播放完畢時回呼 AudioManager 播放下一個串接片段
private final class VoicePlayerDelegateProxy: NSObject, AVAudioPlayerDelegate, @unchecked Sendable {
    private let onFinish: () -> Void

    init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        onFinish()
    }
}
