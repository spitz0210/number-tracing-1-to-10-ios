import Foundation
import CoreGraphics

/// 單次觸控移動後的引擎回饋事件
enum TracingStepEvent: Equatable, Sendable {
    /// 正常沿軌道前進（回傳實際原始正規化筆跡點位與進度 0...1，不進行磁吸修正）
    case progressed(point: CGPoint, strokeProgress: CGFloat)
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

/// 數字描寫核心引擎：負責筆順管理、真實筆跡記錄、進度追蹤與無挫折引導（無磁吸拉扯）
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

    /// 開始觸控（輸入正規化座標 0...1，保留原始手寫位置不做磁吸）
    @discardableResult
    func beginTouch(at normalizedPoint: CGPoint) -> TracingStepEvent {
        guard !isNumberComplete else { return .idle }
        let points = currentGuidePoints
        guard !points.isEmpty else { return .idle }

        let target = points[min(currentPointIndex, points.count - 1)]
        let dist = hypot(normalizedPoint.x - target.x, normalizedPoint.y - target.y)
        let startRadius = forgivenessLevel.normalizedToleranceRadius * 1.25

        if dist <= startRadius {
            isDraggingActiveStroke = true
            consecutiveOffPathMoves = 0
            appendRawPoint(normalizedPoint)
            return .progressed(
                point: normalizedPoint,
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

    /// 持續拖曳觸控（1:1 呈現真實手寫筆跡，不進行任何磁吸修正）
    @discardableResult
    func moveTouch(to normalizedPoint: CGPoint) -> TracingStepEvent {
        guard !isNumberComplete else { return .idle }
        let points = currentGuidePoints
        guard points.count >= 2 else { return .idle }

        // 若起手時稍微偏離，滑動經過目標起點附近時仍可自然開始
        if !isDraggingActiveStroke {
            return beginTouch(at: normalizedPoint)
        }

        // 使用貼合手速的局部前瞻視窗，避免在轉彎或封閉曲線（如 6、8、9、0）跳點提早結束
        let maxLookahead = min(10, max(5, points.count / 10))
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

        let toleranceRadius = forgivenessLevel.normalizedToleranceRadius
        guard bestDistance <= toleranceRadius else {
            consecutiveOffPathMoves += 1
            if consecutiveOffPathMoves >= 18 {
                consecutiveOffPathMoves = 0
                return .needsGentleGuidance
            }
            return .outOfCorridor
        }

        consecutiveOffPathMoves = 0
        appendRawPoint(normalizedPoint)

        if bestIndex > currentPointIndex {
            currentPointIndex = bestIndex
        }

        let progress = CGFloat(currentPointIndex) / CGFloat(points.count - 1)
        let endPoint = points[points.count - 1]
        let distanceToEnd = hypot(normalizedPoint.x - endPoint.x, normalizedPoint.y - endPoint.y)

        // 必須沿著筆畫一路畫到最後面，且觸控實際抵達終點圈範圍內才算完成，絕不提早結束
        if progress >= forgivenessLevel.completionThreshold
            && distanceToEnd <= forgivenessLevel.normalizedEndPointReachRadius {
            return finishCurrentStroke()
        }

        return .progressed(point: normalizedPoint, strokeProgress: progress)
    }

    /// 結束觸控（幼童中途抬手也沒關係，進度會保留並亮起目前的脈動光點等待繼續）
    func endTouch() {
        isDraggingActiveStroke = false
    }

    private func appendRawPoint(_ point: CGPoint) {
        if let last = activeTracedNormalizedPoints.last {
            if hypot(point.x - last.x, point.y - last.y) >= 0.004 {
                activeTracedNormalizedPoints.append(point)
            }
        } else {
            activeTracedNormalizedPoints.append(point)
        }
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
}
