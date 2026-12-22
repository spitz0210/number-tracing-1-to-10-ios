import Foundation
import Observation

/// 應用程式核心狀態管理與本機進度儲存
@MainActor
@Observable
final class AppStore {
    private enum StorageKey {
        static let unlockedNumbers = "number_tracing_unlocked_numbers_v1"
        static let completionCounts = "number_tracing_completion_counts_v1"
        static let settings = "number_tracing_settings_v1"
        static let cookiesFed = "number_tracing_cookies_fed_v1"
        static let practiceCurrentRounds = "number_tracing_practice_rounds_v1"
        static let practiceCompletedSets = "number_tracing_practice_sets_v1"
    }

    var unlockedStickerNumbers: Set<Int> {
        didSet { saveUnlockedNumbers() }
    }

    var completionCounts: [Int: Int] {
        didSet { saveCompletionCounts() }
    }

    var settings: AppSettings {
        didSet { saveSettings() }
    }

    var totalCookiesFed: Int {
        didSet {
            UserDefaults.standard.set(totalCookiesFed, forKey: StorageKey.cookiesFed)
        }
    }

    /// 每個數字目前的運筆練習回合（1...10）
    var practiceCurrentRounds: [Int: Int] {
        didSet { savePracticeRounds() }
    }

    /// 每個數字完成整輪 10 次運筆練習的次數
    var practiceCompletedSets: [Int: Int] {
        didSet { savePracticeSets() }
    }

    init() {
        let defaults = UserDefaults.standard

        if let savedArray = defaults.array(forKey: StorageKey.unlockedNumbers) as? [Int] {
            self.unlockedStickerNumbers = Set(savedArray)
        } else {
            self.unlockedStickerNumbers = []
        }

        if let data = defaults.data(forKey: StorageKey.completionCounts),
           let decoded = try? JSONDecoder().decode([Int: Int].self, from: data) {
            self.completionCounts = decoded
        } else {
            self.completionCounts = [:]
        }

        if let data = defaults.data(forKey: StorageKey.settings),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            self.settings = decoded
        } else {
            self.settings = AppSettings()
        }

        self.totalCookiesFed = defaults.integer(forKey: StorageKey.cookiesFed)

        if let data = defaults.data(forKey: StorageKey.practiceCurrentRounds),
           let decoded = try? JSONDecoder().decode([Int: Int].self, from: data) {
            self.practiceCurrentRounds = decoded
        } else {
            self.practiceCurrentRounds = [:]
        }

        if let data = defaults.data(forKey: StorageKey.practiceCompletedSets),
           let decoded = try? JSONDecoder().decode([Int: Int].self, from: data) {
            self.practiceCompletedSets = decoded
        } else {
            self.practiceCompletedSets = [:]
        }
    }

    var unlockedStickerCount: Int {
        unlockedStickerNumbers.count
    }

    /// 收集滿 10 張貼紙即解鎖「餵小動物吃餅乾」互動小遊戲
    var isMiniGameUnlocked: Bool {
        unlockedStickerNumbers.count >= 10
    }

    func isUnlocked(_ number: Int) -> Bool {
        unlockedStickerNumbers.contains(number)
    }

    func completionCount(for number: Int) -> Int {
        completionCounts[number] ?? 0
    }

    /// 記錄數字描寫完成並解鎖對應貼紙，回傳是否為首次解鎖
    @discardableResult
    func markNumberCompleted(_ number: Int) -> Bool {
        let isFirstUnlock = !unlockedStickerNumbers.contains(number)
        unlockedStickerNumbers.insert(number)
        completionCounts[number, default: 0] += 1
        return isFirstUnlock
    }

    func practiceRound(for number: Int) -> Int {
        max(1, min(PracticeSessionState.totalRounds, practiceCurrentRounds[number] ?? 1))
    }

    func practiceCompletedSetCount(for number: Int) -> Int {
        practiceCompletedSets[number] ?? 0
    }

    func setPracticeRound(_ round: Int, for number: Int) {
        practiceCurrentRounds[number] = max(1, min(PracticeSessionState.totalRounds, round))
    }

    func markPracticeSetCompleted(for number: Int) {
        practiceCompletedSets[number, default: 0] += 1
        practiceCurrentRounds[number] = 1
    }

    /// 家長功能：重置學習進度
    func resetProgress() {
        unlockedStickerNumbers = []
        completionCounts = [:]
        totalCookiesFed = 0
        practiceCurrentRounds = [:]
        practiceCompletedSets = [:]
    }

    /// 家長／測試功能：快速解鎖全 10 張貼紙以預覽收集冊與互動小遊戲
    func unlockAllStickersForPreview() {
        unlockedStickerNumbers = Set(1...10)
    }

    private func saveUnlockedNumbers() {
        UserDefaults.standard.set(Array(unlockedStickerNumbers).sorted(), forKey: StorageKey.unlockedNumbers)
    }

    private func saveCompletionCounts() {
        if let encoded = try? JSONEncoder().encode(completionCounts) {
            UserDefaults.standard.set(encoded, forKey: StorageKey.completionCounts)
        }
    }

    private func saveSettings() {
        if let encoded = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(encoded, forKey: StorageKey.settings)
        }
    }

    private func savePracticeRounds() {
        if let encoded = try? JSONEncoder().encode(practiceCurrentRounds) {
            UserDefaults.standard.set(encoded, forKey: StorageKey.practiceCurrentRounds)
        }
    }

    private func savePracticeSets() {
        if let encoded = try? JSONEncoder().encode(practiceCompletedSets) {
            UserDefaults.standard.set(encoded, forKey: StorageKey.practiceCompletedSets)
        }
    }
}
