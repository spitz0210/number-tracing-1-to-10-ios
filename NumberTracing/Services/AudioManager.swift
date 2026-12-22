import Foundation
import AVFoundation
import UIKit

/// 低延遲、無壓力的柔和音效與繁體中文語音管理員
/// 採用 AVAudioEngine 即時合成柔和木琴／鈴聲波形，不依賴外部音檔，確保 0.5 秒內即時回饋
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

    private var lastSparkleSoundTime: TimeInterval = 0
    private var lastGuidanceSpeechTime: TimeInterval = 0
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
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers, .duckOthers])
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

    // MARK: - 語音提示（AVSpeechSynthesizer 台灣國語腔調 zh-TW）

    /// 以清晰、緩慢、溫和的台灣國語腔調朗讀文字
    func speak(_ text: String, settings: AppSettings, interrupt: Bool = true) {
        guard settings.voiceEnabled else { return }

        if interrupt && speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = preferredTaiwanMandarinVoice()
        utterance.rate = max(0.30, min(0.55, settings.speechRate))
        utterance.pitchMultiplier = 1.04 // 保持自然溫暖的台灣國語聲線
        utterance.volume = max(0.1, min(1.0, settings.soundVolume))
        utterance.preUtteranceDelay = 0.02
        utterance.postUtteranceDelay = 0.05

        speechSynthesizer.speak(utterance)
    }

    /// 無挫折溫和台灣國語鼓勵（內建冷卻時間避免重複碎念造成焦慮）
    func speakGentleEncouragement(settings: AppSettings) {
        let now = Date().timeIntervalSinceReferenceDate
        guard now - lastGuidanceSpeechTime >= 4.5 else { return }
        lastGuidanceSpeechTime = now

        let prompts = [
            "沒關係喔，我們再試一次看看！",
            "跟著亮亮的小點點慢慢畫到終點喔！",
            "慢慢來，從發光的小點點開始畫喔！"
        ]
        let chosen = prompts[Int(now) % prompts.count]
        speak(chosen, settings: settings, interrupt: true)
    }

    func stopSpeaking() {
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

    // MARK: - 寫完後多變的英文正向稱讚（AVSpeechSynthesizer en-US）

    /// 以溫暖有活力的英文語音朗讀稱讚句子
    func speakEnglish(_ text: String, settings: AppSettings, interrupt: Bool = true) {
        guard settings.voiceEnabled else { return }

        if interrupt && speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = preferredEnglishVoice()
        utterance.rate = max(0.32, min(0.54, settings.speechRate + 0.02))
        utterance.pitchMultiplier = 1.10
        utterance.volume = max(0.1, min(1.0, settings.soundVolume))
        utterance.preUtteranceDelay = 0.02
        utterance.postUtteranceDelay = 0.05

        speechSynthesizer.speak(utterance)
    }

    /// 描寫完成一個數字時，隨機輪換各種熱情的英文稱讚（不連續重複同一句）
    func speakEnglishWritingPraise(for item: NumberItem, settings: AppSettings) {
        let praises = [
            "Awesome job! You wrote number \(item.englishWord)!",
            "Way to go! You are a superstar!",
            "Wonderful writing! I am so proud of you!",
            "Fantastic! High five, little artist!",
            "Amazing work! Number \(item.englishWord) looks great!",
            "Bravo! You did an awesome job!",
            "Yay! You are getting better and better!",
            "Super duper! What a wonderful number \(item.englishWord)!",
            "You nailed it! Keep up the great work!",
            "Brilliant! You unlocked the \(item.englishStickerTitle) sticker!"
        ]
        let idx = nextNonRepeatingIndex(count: praises.count, previous: lastTracingPraiseIndex)
        lastTracingPraiseIndex = idx
        speakEnglish(praises[idx], settings: settings, interrupt: true)
    }

    /// 運筆練習模式每寫完一次或完成 10 次時，以多變的英文稱讚鼓勵
    func speakEnglishPracticeRoundPraise(
        round: Int,
        isAllTenDone: Bool,
        item: NumberItem,
        settings: AppSettings
    ) {
        if isAllTenDone {
            let grandPraises = [
                "Hooray! You finished all ten times! You are a writing champion!",
                "Unbelievable! Ten out of ten! High five, superstar!",
                "Awesome job! You practiced number \(item.englishWord) ten times! So proud of you!",
                "Bravo! Ten out of ten! What a fantastic writer you are!",
                "Amazing! You did every single one! Way to go!"
            ]
            let idx = nextNonRepeatingIndex(count: grandPraises.count, previous: lastTenRoundPraiseIndex)
            lastTenRoundPraiseIndex = idx
            speakEnglish(grandPraises[idx], settings: settings, interrupt: true)
            return
        }

        let quickPraises = [
            "Nice job!",
            "Awesome!",
            "Great writing!",
            "You rock!",
            "Wonderful!",
            "Fantastic!",
            "Superstar!",
            "Way to go!",
            "Well done!",
            "Amazing!"
        ]
        let idx = nextNonRepeatingIndex(count: quickPraises.count, previous: lastPracticePraiseIndex)
        lastPracticePraiseIndex = idx

        if round == PracticeSessionState.outlineRounds {
            speakEnglish("\(quickPraises[idx]) Now try writing number \(item.englishWord) on the white paper!", settings: settings, interrupt: true)
        } else {
            speakEnglish("\(quickPraises[idx]) Round \(round) complete!", settings: settings, interrupt: true)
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

    /// 請小動物吃水果的可愛清脆雙音
    func playFruitMunch(settings: AppSettings) {
        guard settings.soundEffectsEnabled else { return }
        let vol = 0.22 * settings.soundVolume
        playSoftTone(frequency: 523.25, duration: 0.10, amplitude: vol)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(80))
            self.playSoftTone(frequency: 783.99, duration: 0.16, amplitude: vol)
        }
        triggerLightHaptic()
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
