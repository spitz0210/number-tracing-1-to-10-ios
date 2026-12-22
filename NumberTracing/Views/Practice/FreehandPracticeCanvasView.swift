import SwiftUI
import UIKit

/// 運筆練習自由手寫畫布（UIKit UIBezierPath）：
/// - 前 2 次顯示淡淡的數字輪廓供描寫（由 outlineOpacity 控制）
/// - 後 8 次為單純純白底自由手寫練習（outlineOpacity == 0）
/// - 支援 Apple Pencil 120Hz Coalesced Touches 與手指滑順運筆
struct FreehandPracticeCanvasView: UIViewRepresentable {
    let number: Int
    let outlineOpacity: CGFloat
    let inkColor: UIColor
    let clearToken: Int
    let undoToken: Int
    let onHasInkChanged: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> FreehandPracticeUIView {
        let view = FreehandPracticeUIView()
        view.backgroundColor = .white
        view.isMultipleTouchEnabled = false
        view.number = number
        view.outlineOpacity = outlineOpacity
        view.inkColor = inkColor
        view.onHasInkChanged = { hasInk in
            context.coordinator.parent.onHasInkChanged(hasInk)
        }
        context.coordinator.lastClearToken = clearToken
        context.coordinator.lastUndoToken = undoToken
        return view
    }

    func updateUIView(_ uiView: FreehandPracticeUIView, context: Context) {
        context.coordinator.parent = self
        let needsRedraw = (uiView.number != number)
            || (abs(uiView.outlineOpacity - outlineOpacity) > 0.001)
            || (uiView.inkColor != inkColor)

        uiView.number = number
        uiView.outlineOpacity = outlineOpacity
        uiView.inkColor = inkColor

        if context.coordinator.lastClearToken != clearToken {
            context.coordinator.lastClearToken = clearToken
            uiView.clearAllStrokes()
        } else if context.coordinator.lastUndoToken != undoToken {
            context.coordinator.lastUndoToken = undoToken
            uiView.undoLastStroke()
        } else if needsRedraw {
            uiView.setNeedsDisplay()
        }
    }

    final class Coordinator {
        var parent: FreehandPracticeCanvasView
        var lastClearToken: Int = 0
        var lastUndoToken: Int = 0

        init(parent: FreehandPracticeCanvasView) {
            self.parent = parent
        }
    }
}

/// 負責純白底渲染、淡淡數字輪廓與滑順二次貝茲自由手寫筆跡的 UIView
final class FreehandPracticeUIView: UIView {
    var number: Int = 1 {
        didSet {
            if oldValue != number {
                sampledGuideStrokes = NumberStrokeLibrary.strokes(for: number).map {
                    $0.sampledPoints(stepDistance: 0.014)
                }
                setNeedsDisplay()
            }
        }
    }

    /// 0 代表完全純白底（第 3～10 次）；> 0 代表顯示淡淡數字輪廓（第 1～2 次或偷看提示）
    var outlineOpacity: CGFloat = 0.24 {
        didSet { setNeedsDisplay() }
    }

    var inkColor: UIColor = UIColor(red: 0.14, green: 0.20, blue: 0.27, alpha: 1.0) {
        didSet { setNeedsDisplay() }
    }

    var onHasInkChanged: ((Bool) -> Void)?

    private struct InkStroke {
        var points: [CGPoint]
        var color: UIColor
    }

    private var sampledGuideStrokes: [[CGPoint]] = NumberStrokeLibrary.strokes(for: 1).map {
        $0.sampledPoints(stepDistance: 0.014)
    }
    private var completedStrokes: [InkStroke] = []
    private var activeStroke: InkStroke?

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentMode = .redraw
        backgroundColor = .white
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        contentMode = .redraw
        backgroundColor = .white
    }

    var hasInk: Bool {
        !completedStrokes.isEmpty || (activeStroke?.points.isEmpty == false)
    }

    func clearAllStrokes() {
        completedStrokes.removeAll()
        activeStroke = nil
        let currentHasInk = hasInk
        DispatchQueue.main.async { [weak self] in
            self?.onHasInkChanged?(currentHasInk)
        }
        setNeedsDisplay()
    }

    func undoLastStroke() {
        if activeStroke != nil {
            activeStroke = nil
        } else if !completedStrokes.isEmpty {
            completedStrokes.removeLast()
        }
        let currentHasInk = hasInk
        DispatchQueue.main.async { [weak self] in
            self?.onHasInkChanged?(currentHasInk)
        }
        setNeedsDisplay()
    }

    // MARK: - 觸控自由運筆（支援 Apple Pencil 高取樣率與手指）

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let pt = touch.preciseLocation(in: self)
        activeStroke = InkStroke(points: [pt], color: inkColor)
        onHasInkChanged?(true)
        setNeedsDisplay()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, var current = activeStroke else { return }
        let samples = event?.coalescedTouches(for: touch) ?? [touch]
        for sample in samples {
            let pt = sample.preciseLocation(in: self)
            if let last = current.points.last {
                if hypot(pt.x - last.x, pt.y - last.y) >= 1.5 {
                    current.points.append(pt)
                }
            } else {
                current.points.append(pt)
            }
        }
        activeStroke = current
        setNeedsDisplay()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        finishActiveStroke()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        finishActiveStroke()
    }

    private func finishActiveStroke() {
        if let stroke = activeStroke, !stroke.points.isEmpty {
            completedStrokes.append(stroke)
        }
        activeStroke = nil
        onHasInkChanged?(hasInk)
        setNeedsDisplay()
    }

    // MARK: - 繪製：純白底 ->（前兩次）淡淡數字輪廓 -> 自由手寫筆跡

    private var drawingSquare: CGRect {
        let side = min(bounds.width, bounds.height)
        let originX = (bounds.width - side) * 0.5
        let originY = (bounds.height - side) * 0.5
        return CGRect(x: originX, y: originY, width: side, height: side)
    }

    private func toViewPoint(_ normalized: CGPoint, in sq: CGRect) -> CGPoint {
        CGPoint(
            x: sq.minX + normalized.x * sq.width,
            y: sq.minY + normalized.y * sq.height
        )
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }

        // 1. 純淨白底
        UIColor.white.setFill()
        ctx.fill(rect)

        let sq = drawingSquare
        guard sq.width > 20 else { return }

        // 2. 前兩次練習時顯示淡淡的數字輪廓（第 3～10 次 outlineOpacity == 0，維持單純白底）
        if outlineOpacity > 0.005 {
            drawFaintNumberOutline(in: sq, opacity: outlineOpacity)
        }

        // 3. 繪製已完成的與正在書寫的自由手寫筆跡
        let inkWidth = max(10.0, sq.width * 0.042)
        for stroke in completedStrokes {
            drawSmoothInkStroke(stroke, lineWidth: inkWidth)
        }
        if let active = activeStroke {
            drawSmoothInkStroke(active, lineWidth: inkWidth)
        }
    }

    /// 繪製淡淡的數字輪廓（柔和實心底影 + 輕微外輪廓虛線，清晰好描又不搶眼）
    private func drawFaintNumberOutline(in sq: CGRect, opacity: CGFloat) {
        let silhouetteWidth = sq.width * 0.115

        for points in sampledGuideStrokes {
            guard points.count >= 2 else { continue }
            let path = UIBezierPath()
            path.move(to: toViewPoint(points[0], in: sq))
            for pt in points.dropFirst() {
                path.addLine(to: toViewPoint(pt, in: sq))
            }
            path.lineCapStyle = .round
            path.lineJoinStyle = .round

            // 淡淡的底層數字輪廓填色
            path.lineWidth = silhouetteWidth
            UIColor(red: 0.45, green: 0.54, blue: 0.65, alpha: opacity).setStroke()
            path.stroke()

            // 柔和中空感白芯，讓數字呈現清晰「輪廓」視覺，方便小朋友沿著描
            let innerPath = path.copy() as? UIBezierPath ?? path
            innerPath.lineWidth = silhouetteWidth * 0.72
            UIColor(white: 1.0, alpha: min(0.72, opacity * 3.0)).setStroke()
            innerPath.stroke()
        }
    }

    /// 使用中點二次貝茲曲線平滑連接觸控點，呈現如紙筆般流暢的手寫筆跡
    private func drawSmoothInkStroke(_ stroke: InkStroke, lineWidth: CGFloat) {
        let pts = stroke.points
        guard !pts.isEmpty else { return }

        stroke.color.setStroke()
        stroke.color.setFill()

        if pts.count == 1 {
            let dotRect = CGRect(
                x: pts[0].x - lineWidth * 0.5,
                y: pts[0].y - lineWidth * 0.5,
                width: lineWidth,
                height: lineWidth
            )
            UIBezierPath(ovalIn: dotRect).fill()
            return
        }

        let path = UIBezierPath()
        path.lineWidth = lineWidth
        path.lineCapStyle = .round
        path.lineJoinStyle = .round

        path.move(to: pts[0])
        if pts.count == 2 {
            path.addLine(to: pts[1])
        } else {
            for i in 1..<(pts.count - 1) {
                let mid = CGPoint(
                    x: (pts[i].x + pts[i + 1].x) * 0.5,
                    y: (pts[i].y + pts[i + 1].y) * 0.5
                )
                path.addQuadCurve(to: mid, controlPoint: pts[i])
            }
            if let last = pts.last {
                path.addLine(to: last)
            }
        }
        path.stroke()
    }
}
