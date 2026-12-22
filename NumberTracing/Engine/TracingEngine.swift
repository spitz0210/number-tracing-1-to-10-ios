import Foundation
import CoreGraphics

/// 單次觸控移動後的引擎回饋事件
enum TracingStepEvent: Equatable, Sendable {
    /// 正常吸附前進（回傳已吸附至軌道的正規化點位與進度 0...1）
    case progressed(snappedPoint: CGPoint, strokeProgress: CGFloat)
    /// 單一筆畫完成（尚有下一筆畫）
    case strokeCompleted(completedStrokeIndex: Int)
    /// 整個數字的所有筆畫皆完成
    case numberCompleted
    /// 觸控超出軌道範圍，但尚未達溫和提示門檻
    case outOfCorridor
    /// 持續偏離軌道，觸發無挫折溫和引導提示
    case needsGentleGuidance
    /// 無變化（例如已全部完成或停在原地）
    case idle
}

/// 數字描寫核心引擎：負責筆順管理、動態磁吸修正、進度追蹤與無挫折引導
final class TracingEngine {
    let number: Int
    let guideStrokes: [GuideStroke]
    let sampledStrokes: [[CGPoint]]

    var forgivenessLevel: ForgivenessLevel

    private(set) var currentStrokeIndex: Int = 0
    private(set) var currentPointIndex: Int = 0
    private(set) var completedStrokeIndices: Set<Int> = []
    private(set) var activeTracedNormalizedPoints: [CGPoint] = []
    private(set) var completedTracedNormalizedPaths: [[CGPoint]] = []
    private(set) var isNumberComplete: Bool = false

    /// 追蹤連續偏離軌道的觸控次數，用來溫和提示而非顯示紅叉
    private var consecutiveOffPathMoves: Int = 0
    private var isDraggingActiveStroke: Bool = false

    init(number: Int, forgivenessLevel: ForgivenessLevel = .extraGentle) {
        self.number = number
        self.forgivenessLevel = forgivenessLevel
        let strokes = NumberStrokeLibrary.strokes(for: number)
        self.guideStrokes = strokes
        self.sampledStrokes = strokes.map { $0.sampledPoints(stepDistance: 0.012) }
    }

    var currentGuidePoints: [CGPoint] {
        guard currentStrokeIndex < sampledStrokes.count else { return [] }
        return sampledStrokes[currentStrokeIndex]
    }

    /// 當前應對準的脈動光點位置（正規化 0...1）
    var targetPulsePoint: CGPoint? {
        guard !isNumberComplete, currentStrokeIndex < sampledStrokes.count else { return nil }
        let points = sampledStrokes[currentStrokeIndex]
        guard !points.isEmpty else { return nil }
        let clamped = min(currentPointIndex, points.count - 1)
        return points[clamped]
    }

    /// 整體數字完成度（0...1）
    var overallProgress: CGFloat {
        guard !sampledStrokes.isEmpty else { return 0 }
        if isNumberComplete { return 1.0 }
        let strokeShare = 1.0 / CGFloat(sampledStrokes.count)
        let doneShare = CGFloat(completedStrokeIndices.count) * strokeShare
        let currentPoints = currentGuidePoints
        let activeShare: CGFloat
        if currentPoints.count > 1 {
            activeShare = (CGFloat(currentPointIndex) / CGFloat(currentPoints.count - 1)) * strokeShare
        } else {
            activeShare = 0
        }
        return min(1.0, doneShare + activeShare)
    }

    /// 重置整個數字重新練習
    func resetAll() {
        currentStrokeIndex = 0
        currentPointIndex = 0
        completedStrokeIndices = []
        activeTracedNormalizedPoints = []
        completedTracedNormalizedPaths = []
        isNumberComplete = false
        consecutiveOffPathMoves = 0
        isDraggingActiveStroke = false
    }

    /// 僅重畫目前這一筆（保留已完成的筆畫，降低挫折感）
    func resetCurrentStroke() {
        guard !isNumberComplete else {
            resetAll()
            return
        }
        currentPointIndex = 0
        activeTracedNormalizedPoints = []
        consecutiveOffPathMoves = 0
        isDraggingActiveStroke = false
    }

    /// 開始觸控（輸入正規化座標 0...1）
    @discardableResult
    func beginTouch(at normalizedPoint: CGPoint) -> TracingStepEvent {
        guard !isNumberComplete else { return .idle }
        let points = currentGuidePoints
        guard !points.isEmpty else { return .idle }

        let target = points[min(currentPointIndex, points.count - 1)]
        let dist = hypot(normalizedPoint.x - target.x, normalizedPoint.y - target.y)
        let startRadius = forgivenessLevel.normalizedSnapRadius * 1.25

        if dist <= startRadius {
            isDraggingActiveStroke = true
            consecutiveOffPathMoves = 0
            let snapped = blend(from: normalizedPoint, to: target, strength: forgivenessLevel.magneticStrength)
            if activeTracedNormalizedPoints.isEmpty {
                activeTracedNormalizedPoints.append(points[0])
            }
            if activeTracedNormalizedPoints.last != snapped {
                activeTracedNormalizedPoints.append(snapped)
            }
            return .progressed(
                snappedPoint: snapped,
                strokeProgress: CGFloat(currentPointIndex) / CGFloat(max(points.count - 1, 1))
            )
        } else {
            isDraggingActiveStroke = false
            consecutiveOffPathMoves += 1
            if consecutiveOffPathMoves >= 3 {
                consecutiveOffPathMoves = 0
                return .needsGentleGuidance
            }
            return .outOfCorridor
        }
    }

    /// 持續拖曳觸控（支援手指與 Apple Pencil 連續點位）
    @discardableResult
    func moveTouch(to normalizedPoint: CGPoint) -> TracingStepEvent {
        guard !isNumberComplete else { return .idle }
        let points = currentGuidePoints
        guard points.count >= 2 else { return .idle }

        // 若起手時稍微偏離，但滑動過程中進入目標點附近，仍溫柔自動接上軌道
        if !isDraggingActiveStroke {
            let beginEvent = beginTouch(at: normalizedPoint)
            if case .progressed = beginEvent {
                return beginEvent
            }
            return beginEvent
        }

        // 在合理前瞻視窗內搜尋最近軌道點，避免跳筆或切西瓜，同時維持順暢手感
        let maxLookahead = max(14, points.count / 4)
        let searchEnd = min(points.count - 1, currentPointIndex + maxLookahead)
        let searchStart = max(0, currentPointIndex - 2)

        var bestIndex = currentPointIndex
        var bestDistance = CGFloat.greatestFiniteMagnitude

        for idx in searchStart...searchEnd {
            let candidate = points[idx]
            let d = hypot(normalizedPoint.x - candidate.x, normalizedPoint.y - candidate.y)
            if d < bestDistance {
                bestDistance = d
                bestIndex = idx
            }
        }

        let snapRadius = forgivenessLevel.normalizedSnapRadius
        guard bestDistance <= snapRadius else {
            consecutiveOffPathMoves += 1
            if consecutiveOffPathMoves >= 18 {
                consecutiveOffPathMoves = 0
                return .needsGentleGuidance
            }
            return .outOfCorridor
        }

        consecutiveOffPathMoves = 0

        // 只往前推進（不因手抖倒退），並依序補點讓彩虹筆跡連續無斷裂
        if bestIndex > currentPointIndex {
            for stepIdx in (currentPointIndex + 1)...bestIndex {
                let guidePt = points[stepIdx]
                let snapped: CGPoint
                if stepIdx == bestIndex {
                    snapped = blend(
                        from: normalizedPoint,
                        to: guidePt,
                        strength: forgivenessLevel.magneticStrength
                    )
                } else {
                    snapped = guidePt
                }
                activeTracedNormalizedPoints.append(snapped)
            }
            currentPointIndex = bestIndex
        }

        let progress = CGFloat(currentPointIndex) / CGFloat(points.count - 1)

        // 達到高容錯自動完成門檻，柔和補齊尾段建立成就感
        if progress >= forgivenessLevel.autoCompleteThreshold {
            if currentPointIndex < points.count - 1 {
                for remainingIdx in (currentPointIndex + 1)..<points.count {
                    activeTracedNormalizedPoints.append(points[remainingIdx])
                }
            }
            return finishCurrentStroke()
        }

        let snappedDisplay = activeTracedNormalizedPoints.last ?? points[currentPointIndex]
        return .progressed(snappedPoint: snappedDisplay, strokeProgress: progress)
    }

    /// 結束觸控（幼童中途抬手也沒關係，進度會保留並亮起目前的脈動光點等待繼續）
    func endTouch() {
        isDraggingActiveStroke = false
    }

    private func finishCurrentStroke() -> TracingStepEvent {
        let finishedIndex = currentStrokeIndex
        completedStrokeIndices.insert(finishedIndex)
        completedTracedNormalizedPaths.append(activeTracedNormalizedPoints)
        activeTracedNormalizedPoints = []
        currentPointIndex = 0
        isDraggingActiveStroke = false
        consecutiveOffPathMoves = 0

        if finishedIndex + 1 < sampledStrokes.count {
            currentStrokeIndex = finishedIndex + 1
            return .strokeCompleted(completedStrokeIndex: finishedIndex)
        } else {
            isNumberComplete = true
            return .numberCompleted
        }
    }

    private func blend(from raw: CGPoint, to guide: CGPoint, strength: CGFloat) -> CGPoint {
        let s = max(0, min(1, strength))
        return CGPoint(
            x: raw.x + (guide.x - raw.x) * s,
            y: raw.y + (guide.y - raw.y) * s
        )
    }
}
