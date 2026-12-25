import XCTest
@testable import NumberTracing

final class TracingEngineTests: XCTestCase {

    func testAllNumbersOneThroughTenHaveValidSampledStrokes() {
        for number in 1...10 {
            let engine = TracingEngine(number: number)
            XCTAssertFalse(engine.guideStrokes.isEmpty, "數字 \(number) 應至少有一筆引導筆畫")
            for strokePoints in engine.sampledStrokes {
                XCTAssertGreaterThanOrEqual(strokePoints.count, 12, "數字 \(number) 的筆畫取樣點應足夠平滑")
                for pt in strokePoints {
                    XCTAssertTrue(pt.x >= 0 && pt.x <= 1, "數字 \(number) X 座標超出正規化範圍")
                    XCTAssertTrue(pt.y >= 0 && pt.y <= 1, "數字 \(number) Y 座標超出正規化範圍")
                }
            }
        }
    }

    func testTracingAllNumbersOneThroughTenPreservesRawPointsWithoutSnapping() {
        for number in 1...10 {
            let engine = TracingEngine(number: number, forgivenessLevel: .extraGentle)
            XCTAssertFalse(engine.isNumberComplete)

            for strokeIdx in 0..<engine.sampledStrokes.count {
                let points = engine.sampledStrokes[strokeIdx]
                guard let first = points.first else {
                    XCTFail("筆畫不應為空")
                    return
                }

                // 加入輕微偏移，驗證保留原始真實筆跡座標（不進行磁吸拉扯）
                let slightlyOffsetStart = CGPoint(x: first.x + 0.03, y: first.y - 0.02)
                let startEvent = engine.beginTouch(at: slightlyOffsetStart)
                if case .progressed(let recordedPoint, _) = startEvent {
                    XCTAssertEqual(recordedPoint.x, slightlyOffsetStart.x, accuracy: 0.0001, "不應磁吸修改 X 座標")
                    XCTAssertEqual(recordedPoint.y, slightlyOffsetStart.y, accuracy: 0.0001, "不應磁吸修改 Y 座標")
                } else {
                    XCTFail("數字 \(number) 第 \(strokeIdx + 1) 筆起點微偏應可開始，實際：\(startEvent)")
                }

                var finishedStroke = false
                for pt in points.dropFirst() {
                    let jittered = CGPoint(x: pt.x + 0.02, y: pt.y - 0.02)
                    let event = engine.moveTouch(to: jittered)
                    switch event {
                    case .progressed(let recordedPoint, _):
                        XCTAssertEqual(recordedPoint.x, jittered.x, accuracy: 0.0001)
                        XCTAssertEqual(recordedPoint.y, jittered.y, accuracy: 0.0001)
                    case .strokeCompleted, .numberCompleted:
                        finishedStroke = true
                    default:
                        break
                    }
                    if finishedStroke { break }
                }
                engine.endTouch()
                XCTAssertTrue(finishedStroke, "數字 \(number) 第 \(strokeIdx + 1) 筆應順利完成")
            }

            XCTAssertTrue(engine.isNumberComplete, "數字 \(number) 全部筆畫完成後應標記完成")
            XCTAssertEqual(engine.overallProgress, 1.0, accuracy: 0.001)
        }
    }

    func testRepeatedOffPathTriggersGentleGuidanceInsteadOfResettingCompletedStrokes() {
        let engine = TracingEngine(number: 10, forgivenessLevel: .standard)

        // 先完成第一筆「1」
        let stroke1 = engine.sampledStrokes[0]
        _ = engine.beginTouch(at: stroke1[0])
        for pt in stroke1.dropFirst() {
            if case .strokeCompleted = engine.moveTouch(to: pt) { break }
        }
        engine.endTouch()
        XCTAssertEqual(engine.currentStrokeIndex, 1)
        XCTAssertTrue(engine.completedStrokeIndices.contains(0))

        // 刻意在遠離起點的位置連續觸碰，應觸發溫和引導而不清除已完成的筆畫
        var triggeredGuidance = false
        for _ in 0..<5 {
            if case .needsGentleGuidance = engine.beginTouch(at: CGPoint(x: 0.02, y: 0.98)) {
                triggeredGuidance = true
            }
        }
        XCTAssertTrue(triggeredGuidance, "連續偏離軌道應觸發無挫折溫和引導事件")
        XCTAssertTrue(engine.completedStrokeIndices.contains(0), "不應因偏離而清除已完成的筆畫")
    }

    func testResetCurrentStrokePreservesEarlierStrokes() {
        let engine = TracingEngine(number: 4, forgivenessLevel: .extraGentle)
        let stroke1 = engine.sampledStrokes[0]
        _ = engine.beginTouch(at: stroke1[0])
        for pt in stroke1.dropFirst() {
            if case .strokeCompleted = engine.moveTouch(to: pt) { break }
        }
        engine.endTouch()

        let stroke2 = engine.sampledStrokes[1]
        _ = engine.beginTouch(at: stroke2[0])
        _ = engine.moveTouch(to: stroke2[stroke2.count / 3])
        engine.endTouch()

        engine.resetCurrentStroke()
        XCTAssertEqual(engine.currentStrokeIndex, 1)
        XCTAssertEqual(engine.currentPointIndex, 0)
        XCTAssertTrue(engine.completedStrokeIndices.contains(0))
    }

    func testPracticeSessionStateTwoOutlineAndEightPureWhiteRounds() {
        var session = PracticeSessionState()

        // 第 1 次：淡淡輪廓
        XCTAssertEqual(session.currentRound, 1)
        XCTAssertTrue(session.hasFaintOutline)
        XCTAssertFalse(session.isPureWhiteFreehand)
        XCTAssertGreaterThan(session.outlineOpacity, 0.2)

        // 第 2 次：更淡的輪廓
        let doneAfter1 = session.completeCurrentRound()
        XCTAssertFalse(doneAfter1)
        XCTAssertEqual(session.currentRound, 2)
        XCTAssertTrue(session.hasFaintOutline)
        XCTAssertGreaterThan(session.outlineOpacity, 0.05)
        XCTAssertLessThan(session.outlineOpacity, 0.2)

        // 第 3～10 次（接下來 8 次）：單純白底自由手寫（outlineOpacity == 0）
        for expectedRound in 3...10 {
            let finished = session.completeCurrentRound()
            XCTAssertFalse(finished)
            XCTAssertEqual(session.currentRound, expectedRound)
            XCTAssertFalse(session.hasFaintOutline)
            XCTAssertTrue(session.isPureWhiteFreehand)
            XCTAssertEqual(session.outlineOpacity, 0.0, accuracy: 0.0001)
        }

        // 完成第 10 次後標記全部完成
        let finishedAllTen = session.completeCurrentRound()
        XCTAssertTrue(finishedAllTen)
        XCTAssertTrue(session.isAllCompleted)
        XCTAssertEqual(session.completedCount, 10)

        // 重置回到第 1 次淡淡輪廓
        session.reset()
        XCTAssertEqual(session.currentRound, 1)
        XCTAssertFalse(session.isAllCompleted)
        XCTAssertTrue(session.hasFaintOutline)
    }

    func testFinalStrokeDoesNotFinishPrematurelyBeforeEndpoint() {
        for number in 1...10 {
            let engine = TracingEngine(number: number, forgivenessLevel: .extraGentle)
            let lastStrokeIdx = engine.sampledStrokes.count - 1

            // 先完成前面的筆畫（若為多筆畫數字）
            for strokeIdx in 0..<lastStrokeIdx {
                let pts = engine.sampledStrokes[strokeIdx]
                _ = engine.beginTouch(at: pts[0])
                for pt in pts.dropFirst() {
                    if case .strokeCompleted = engine.moveTouch(to: pt) { break }
                }
                engine.endTouch()
            }

            // 最後一筆畫到約 85% 時絕不應提早結束
            let finalPoints = engine.sampledStrokes[lastStrokeIdx]
            let cutoffIndex = Int(Double(finalPoints.count - 1) * 0.85)
            _ = engine.beginTouch(at: finalPoints[0])
            for idx in 1...cutoffIndex {
                let event = engine.moveTouch(to: finalPoints[idx])
                XCTAssertNotEqual(event, .numberCompleted, "數字 \(number) 最後一筆在 85% 處不應提早結束")
            }
            XCTAssertFalse(engine.isNumberComplete, "數字 \(number) 尚未畫到終點前不應標記完成")

            // 繼續一路畫到最後一個終點點位即可順利完成
            var completedAtEnd = false
            for idx in (cutoffIndex + 1)..<finalPoints.count {
                if case .numberCompleted = engine.moveTouch(to: finalPoints[idx]) {
                    completedAtEnd = true
                    break
                }
            }
            XCTAssertTrue(completedAtEnd, "數字 \(number) 畫到終點後應順利完成")
            XCTAssertTrue(engine.isNumberComplete)
        }
    }

    func testAllBundledBilingualVoiceClipsExistInAppBundle() {
        let appBundle = Bundle(for: AppStore.self)
        for style in VoiceStyle.bundledPacks {
            for clip in VoiceClip.allClips {
                let url = AudioManager.voiceClipURL(for: clip, style: style, in: appBundle)
                XCTAssertNotNil(url, "缺少語音檔：\(style.rawValue)_\(clip.clipKey).m4a")
            }
        }
    }

    func testVoicePlaybackRateMappingAndLegacySettingsDecoding() throws {
        XCTAssertEqual(AudioManager.playbackRate(for: 0.42), 1.0, accuracy: 0.001)
        XCTAssertGreaterThanOrEqual(AudioManager.playbackRate(for: 0.30), 0.80)
        XCTAssertLessThanOrEqual(AudioManager.playbackRate(for: 0.52), 1.15)

        // 模擬舊版 UserDefaults JSON（尚未包含 voiceStyle 欄位）
        let legacyJSON = """
        {
            "soundVolume": 0.65,
            "speechRate": 0.40,
            "voiceEnabled": true,
            "soundEffectsEnabled": true,
            "forgivenessLevel": "extraGentle",
            "trailStyle": "rainbowMeteor",
            "requireParentalLockToExitTracing": false,
            "calmSensoryMode": false
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(AppSettings.self, from: legacyJSON)
        XCTAssertEqual(decoded.voiceStyle, .livelySister)
        XCTAssertEqual(decoded.soundVolume, 0.65, accuracy: 0.001)
        XCTAssertFalse(decoded.requireParentalLockToExitTracing)
    }
}
