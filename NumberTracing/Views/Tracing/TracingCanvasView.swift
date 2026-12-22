import SwiftUI
import UIKit

/// UIKit UIBezierPath 繪圖核心橋接元件：支援 Apple Pencil 與手指低延遲觸控、筆順虛線箭頭、脈動光點與彩虹軌跡渲染
struct TracingCanvasView: UIViewRepresentable {
    let number: Int
    let forgivenessLevel: ForgivenessLevel
    let trailStyle: TrailStyle
    let calmSensoryMode: Bool
    let resetToken: Int
    let resetStrokeToken: Int
    let guidancePulseToken: Int

    let onSparklePoint: (CGPoint) -> Void
    let onProgressChanged: (CGFloat) -> Void
    let onStrokeCompleted: () -> Void
    let onNumberCompleted: () -> Void
    let onNeedsGentleGuidance: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> TracingTouchUIView {
        let view = TracingTouchUIView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = false
        view.configure(
            number: number,
            forgivenessLevel: forgivenessLevel,
            trailStyle: trailStyle,
            calmSensoryMode: calmSensoryMode
        )
        view.delegate = context.coordinator
        context.coordinator.lastResetToken = resetToken
        context.coordinator.lastResetStrokeToken = resetStrokeToken
        context.coordinator.lastGuidancePulseToken = guidancePulseToken
        return view
    }

    func updateUIView(_ uiView: TracingTouchUIView, context: Context) {
        context.coordinator.parent = self
        uiView.updateConfiguration(
            number: number,
            forgivenessLevel: forgivenessLevel,
            trailStyle: trailStyle,
            calmSensoryMode: calmSensoryMode
        )

        if context.coordinator.lastResetToken != resetToken {
            context.coordinator.lastResetToken = resetToken
            uiView.resetAll()
        }

        if context.coordinator.lastResetStrokeToken != resetStrokeToken {
            context.coordinator.lastResetStrokeToken = resetStrokeToken
            uiView.resetCurrentStroke()
        }

        if context.coordinator.lastGuidancePulseToken != guidancePulseToken {
            context.coordinator.lastGuidancePulseToken = guidancePulseToken
            uiView.triggerGuidanceRipple()
        }
    }

    final class Coordinator: TracingTouchUIViewDelegate {
        var parent: TracingCanvasView
        var lastResetToken: Int = 0
        var lastResetStrokeToken: Int = 0
        var lastGuidancePulseToken: Int = 0

        init(parent: TracingCanvasView) {
            self.parent = parent
        }

        func tracingView(_ view: TracingTouchUIView, didEmitSparkleAt point: CGPoint) {
            parent.onSparklePoint(point)
        }

        func tracingView(_ view: TracingTouchUIView, didUpdateProgress progress: CGFloat) {
            parent.onProgressChanged(progress)
        }

        func tracingViewDidCompleteStroke(_ view: TracingTouchUIView) {
            parent.onStrokeCompleted()
        }

        func tracingViewDidCompleteNumber(_ view: TracingTouchUIView) {
            parent.onNumberCompleted()
        }

        func tracingViewDidRequestGentleGuidance(_ view: TracingTouchUIView) {
            parent.onNeedsGentleGuidance()
        }
    }
}

protocol TracingTouchUIViewDelegate: AnyObject {
    func tracingView(_ view: TracingTouchUIView, didEmitSparkleAt point: CGPoint)
    func tracingView(_ view: TracingTouchUIView, didUpdateProgress progress: CGFloat)
    func tracingViewDidCompleteStroke(_ view: TracingTouchUIView)
    func tracingViewDidCompleteNumber(_ view: TracingTouchUIView)
    func tracingViewDidRequestGentleGuidance(_ view: TracingTouchUIView)
}

/// 負責高效 UIBezierPath 繪製、Apple Pencil / 手指觸控取樣與脈動引導動畫的 UIView
final class TracingTouchUIView: UIView {
    weak var delegate: TracingTouchUIViewDelegate?

    private var engine = TracingEngine(number: 1)
    private var trailStyle: TrailStyle = .rainbowMeteor
    private var calmSensoryMode: Bool = false

    private var displayLink: CADisplayLink?
    private var animationPhase: CGFloat = 0
    private var guidanceHighlightAlpha: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentMode = .redraw
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        contentMode = .redraw
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            startDisplayLink()
        } else {
            stopDisplayLink()
        }
    }

    func configure(
        number: Int,
        forgivenessLevel: ForgivenessLevel,
        trailStyle: TrailStyle,
        calmSensoryMode: Bool
    ) {
        self.engine = TracingEngine(number: number, forgivenessLevel: forgivenessLevel)
        self.trailStyle = trailStyle
        self.calmSensoryMode = calmSensoryMode
        setNeedsDisplay()
    }

    func updateConfiguration(
        number: Int,
        forgivenessLevel: ForgivenessLevel,
        trailStyle: TrailStyle,
        calmSensoryMode: Bool
    ) {
        if engine.number != number {
            engine = TracingEngine(number: number, forgivenessLevel: forgivenessLevel)
            delegate?.tracingView(self, didUpdateProgress: 0)
        } else {
            engine.forgivenessLevel = forgivenessLevel
        }
        self.trailStyle = trailStyle
        self.calmSensoryMode = calmSensoryMode
        setNeedsDisplay()
    }

    func resetAll() {
        engine.resetAll()
        delegate?.tracingView(self, didUpdateProgress: 0)
        setNeedsDisplay()
    }

    func resetCurrentStroke() {
        engine.resetCurrentStroke()
        delegate?.tracingView(self, didUpdateProgress: engine.overallProgress)
        setNeedsDisplay()
    }

    func triggerGuidanceRipple() {
        guidanceHighlightAlpha = 1.0
        setNeedsDisplay()
    }

    // MARK: - DisplayLink 動畫（脈動光點與虛線流動）

    private func startDisplayLink() {
        guard displayLink == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(handleAnimationTick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func handleAnimationTick() {
        let speed: CGFloat = calmSensoryMode ? 0.025 : 0.055
        animationPhase += speed
        if animationPhase > 10_000 {
            animationPhase = 0
        }
        if guidanceHighlightAlpha > 0 {
            guidanceHighlightAlpha = max(0, guidanceHighlightAlpha - 0.015)
        }
        setNeedsDisplay()
    }

    // MARK: - 座標轉換（畫布居中正方形，確保所有裝置比例一致）

    private var drawingSquare: CGRect {
        let side = min(bounds.width, bounds.height)
        let originX = (bounds.width - side) * 0.5
        let originY = (bounds.height - side) * 0.5
        return CGRect(x: originX, y: originY, width: side, height: side)
    }

    private func toViewPoint(_ normalized: CGPoint) -> CGPoint {
        let sq = drawingSquare
        return CGPoint(
            x: sq.minX + normalized.x * sq.width,
            y: sq.minY + normalized.y * sq.height
        )
    }

    private func toNormalizedPoint(_ viewPoint: CGPoint) -> CGPoint {
        let sq = drawingSquare
        guard sq.width > 1, sq.height > 1 else { return .zero }
        return CGPoint(
            x: (viewPoint.x - sq.minX) / sq.width,
            y: (viewPoint.y - sq.minY) / sq.height
        )
    }

    // MARK: - 觸控處理（同時支援 Apple Pencil 120Hz Coalesced Touches 與手指）

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let pt = touch.preciseLocation(in: self)
        let eventResult = engine.beginTouch(at: toNormalizedPoint(pt))
        handleEngineEvent(eventResult)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let samples = event?.coalescedTouches(for: touch) ?? [touch]
        for sample in samples {
            let pt = sample.preciseLocation(in: self)
            let eventResult = engine.moveTouch(to: toNormalizedPoint(pt))
            handleEngineEvent(eventResult)
            if case .numberCompleted = eventResult {
                break
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        engine.endTouch()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        engine.endTouch()
    }

    private func handleEngineEvent(_ result: TracingStepEvent) {
        switch result {
        case .progressed(let rawNormalized, _):
            let viewPoint = toViewPoint(rawNormalized)
            delegate?.tracingView(self, didEmitSparkleAt: viewPoint)
            delegate?.tracingView(self, didUpdateProgress: engine.overallProgress)
            setNeedsDisplay()

        case .strokeCompleted:
            delegate?.tracingView(self, didUpdateProgress: engine.overallProgress)
            delegate?.tracingViewDidCompleteStroke(self)
            setNeedsDisplay()

        case .numberCompleted:
            delegate?.tracingView(self, didUpdateProgress: 1.0)
            delegate?.tracingViewDidCompleteNumber(self)
            setNeedsDisplay()

        case .needsGentleGuidance:
            triggerGuidanceRipple()
            delegate?.tracingViewDidRequestGentleGuidance(self)

        case .outOfCorridor, .idle:
            break
        }
    }

    // MARK: - UIBezierPath 繪製核心

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let sq = drawingSquare
        guard sq.width > 20 else { return }

        drawSubtleWritingLines(in: sq, context: ctx)
        drawGuideRails(in: sq, context: ctx)
        drawActiveStrokeDirectionHints(in: sq, context: ctx)
        drawActiveStrokeEndpointMarker(in: sq)
        drawCompletedAndActiveRainbowTrails(in: sq, context: ctx)
        drawStrokeStartNumbers(in: sq)
        drawPulseGuideDot(in: sq, context: ctx)
    }

    /// 在目前筆畫的真正終點畫出柔和綠色終點圈，讓小朋友知道要順順畫到這裡才結束
    private func drawActiveStrokeEndpointMarker(in sq: CGRect) {
        guard !engine.isNumberComplete,
              let endNormalized = engine.currentGuidePoints.last else { return }

        let center = toViewPoint(endNormalized)
        let radius = sq.width * 0.036
        let ringRect = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )

        let ring = UIBezierPath(ovalIn: ringRect)
        UIColor(red: 0.28, green: 0.66, blue: 0.41, alpha: 0.20).setFill()
        ring.fill()
        UIColor(red: 0.28, green: 0.66, blue: 0.41, alpha: 0.78).setStroke()
        ring.lineWidth = 3.0
        ring.stroke()

        let dotRadius = radius * 0.36
        let dotRect = CGRect(
            x: center.x - dotRadius,
            y: center.y - dotRadius,
            width: dotRadius * 2,
            height: dotRadius * 2
        )
        UIColor(red: 0.28, green: 0.66, blue: 0.41, alpha: 0.90).setFill()
        UIBezierPath(ovalIn: dotRect).fill()
    }

    /// 繪製柔和的練習格參考線（幫助 5 歲兒童建立上下對齊概念）
    private func drawSubtleWritingLines(in sq: CGRect, context: CGContext) {
        context.saveGState()
        let lineColor = UIColor(red: 0.78, green: 0.85, blue: 0.92, alpha: 0.45)
        lineColor.setStroke()

        let ys: [CGFloat] = [0.18, 0.50, 0.82]
        for (index, yRatio) in ys.enumerated() {
            let y = sq.minY + sq.height * yRatio
            let path = UIBezierPath()
            path.move(to: CGPoint(x: sq.minX + sq.width * 0.08, y: y))
            path.addLine(to: CGPoint(x: sq.maxX - sq.width * 0.08, y: y))
            path.lineWidth = 1.5
            if index == 1 {
                path.setLineDash([8, 8], count: 2, phase: 0)
            }
            path.stroke()
        }
        context.restoreGState()
    }

    /// 繪製寬版柔和導軌（目前筆畫清楚標示，尚未輪到的筆畫淡化以降低視覺干擾）
    private func drawGuideRails(in sq: CGRect, context: CGContext) {
        let railWidth = sq.width * 0.135

        for (strokeIdx, points) in engine.sampledStrokes.enumerated() {
            guard points.count >= 2 else { continue }
            let bezier = makeBezierPath(fromNormalized: points)
            bezier.lineWidth = railWidth
            bezier.lineCapStyle = .round
            bezier.lineJoinStyle = .round

            let isCurrent = (strokeIdx == engine.currentStrokeIndex && !engine.isNumberComplete)
            let isCompleted = engine.completedStrokeIndices.contains(strokeIdx)

            if isCompleted {
                UIColor(red: 0.86, green: 0.95, blue: 0.89, alpha: 0.85).setStroke()
            } else if isCurrent {
                UIColor(red: 0.85, green: 0.91, blue: 0.97, alpha: 0.95).setStroke()
            } else {
                UIColor(red: 0.91, green: 0.94, blue: 0.97, alpha: 0.55).setStroke()
            }
            bezier.stroke()

            // 為目前筆畫加上柔和外框，提高高對比視覺引導
            if isCurrent {
                context.saveGState()
                let borderPath = makeBezierPath(fromNormalized: points)
                borderPath.lineWidth = railWidth + 4
                borderPath.lineCapStyle = .round
                borderPath.lineJoinStyle = .round
                UIColor(red: 0.58, green: 0.74, blue: 0.90, alpha: 0.25).setStroke()
                borderPath.stroke()
                context.restoreGState()
            }
        }
    }

    /// 繪製動態流動虛線與方向箭頭，清楚指示書寫方向
    private func drawActiveStrokeDirectionHints(in sq: CGRect, context: CGContext) {
        guard !engine.isNumberComplete else { return }
        let points = engine.currentGuidePoints
        guard points.count >= 2 else { return }

        context.saveGState()
        let dashPath = makeBezierPath(fromNormalized: points)
        dashPath.lineWidth = max(3.5, sq.width * 0.011)
        dashPath.lineCapStyle = .round
        dashPath.lineJoinStyle = .round
        let dashPhase = -(animationPhase * 16).truncatingRemainder(dividingBy: 28)
        dashPath.setLineDash([12, 16], count: 2, phase: dashPhase)
        UIColor(red: 0.43, green: 0.59, blue: 0.75, alpha: 0.85).setStroke()
        dashPath.stroke()
        context.restoreGState()

        // 在尚未描寫完成的路徑段上均勻繪製方向小箭頭
        let arrowSpacing = max(14, points.count / 4)
        var idx = max(engine.currentPointIndex + 8, 8)
        while idx < points.count - 4 {
            let p1 = toViewPoint(points[idx - 2])
            let p2 = toViewPoint(points[idx + 2])
            let angle = atan2(p2.y - p1.y, p2.x - p1.x)
            drawChevronArrow(at: toViewPoint(points[idx]), angle: angle, size: sq.width * 0.028)
            idx += arrowSpacing
        }
    }

    private func drawChevronArrow(at center: CGPoint, angle: CGFloat, size: CGFloat) {
        let path = UIBezierPath()
        let wingAngle: CGFloat = .pi * 0.78

        let left = CGPoint(
            x: center.x + cos(angle + wingAngle) * size,
            y: center.y + sin(angle + wingAngle) * size
        )
        let right = CGPoint(
            x: center.x + cos(angle - wingAngle) * size,
            y: center.y + sin(angle - wingAngle) * size
        )

        path.move(to: left)
        path.addLine(to: center)
        path.addLine(to: right)
        path.lineWidth = max(3.0, size * 0.30)
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        UIColor(red: 0.35, green: 0.56, blue: 0.78, alpha: 0.90).setStroke()
        path.stroke()
    }

    /// 以繽紛彩虹漸層繪製已描寫的筆跡
    private func drawCompletedAndActiveRainbowTrails(in sq: CGRect, context: CGContext) {
        let strokeWidth = sq.width * 0.105

        for completedPoints in engine.completedTracedNormalizedPaths {
            drawGradientStroke(normalizedPoints: completedPoints, width: strokeWidth, in: sq, context: context)
        }

        if engine.activeTracedNormalizedPoints.count >= 2 {
            drawGradientStroke(
                normalizedPoints: engine.activeTracedNormalizedPoints,
                width: strokeWidth,
                in: sq,
                context: context
            )
        }
    }

    private func drawGradientStroke(
        normalizedPoints: [CGPoint],
        width: CGFloat,
        in sq: CGRect,
        context: CGContext
    ) {
        guard normalizedPoints.count >= 2 else { return }
        let bezier = makeBezierPath(fromNormalized: normalizedPoints)
        let strokedCGPath = bezier.cgPath.copy(
            strokingWithWidth: width,
            lineCap: .round,
            lineJoin: .round,
            miterLimit: 4
        )

        let colors: [CGColor]
        switch trailStyle {
        case .rainbowMeteor:
            colors = [
                UIColor(red: 1.00, green: 0.48, blue: 0.48, alpha: 1.0).cgColor,
                UIColor(red: 1.00, green: 0.69, blue: 0.33, alpha: 1.0).cgColor,
                UIColor(red: 0.96, green: 0.80, blue: 0.28, alpha: 1.0).cgColor,
                UIColor(red: 0.35, green: 0.77, blue: 0.52, alpha: 1.0).cgColor,
                UIColor(red: 0.31, green: 0.65, blue: 0.91, alpha: 1.0).cgColor,
                UIColor(red: 0.56, green: 0.50, blue: 0.92, alpha: 1.0).cgColor
            ]
        case .twinklingStars:
            colors = [
                UIColor(red: 1.00, green: 0.78, blue: 0.28, alpha: 1.0).cgColor,
                UIColor(red: 1.00, green: 0.62, blue: 0.36, alpha: 1.0).cgColor,
                UIColor(red: 0.96, green: 0.84, blue: 0.36, alpha: 1.0).cgColor
            ]
        case .gentleBubbles:
            colors = [
                UIColor(red: 0.36, green: 0.76, blue: 0.92, alpha: 1.0).cgColor,
                UIColor(red: 0.45, green: 0.82, blue: 0.74, alpha: 1.0).cgColor,
                UIColor(red: 0.58, green: 0.68, blue: 0.94, alpha: 1.0).cgColor
            ]
        }

        guard let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors as CFArray,
            locations: nil
        ) else { return }

        context.saveGState()
        context.addPath(strokedCGPath)
        context.clip()
        context.drawLinearGradient(
            gradient,
            start: CGPoint(x: sq.minX, y: sq.minY),
            end: CGPoint(x: sq.maxX, y: sq.maxY),
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
        context.restoreGState()
    }

    /// 若為多筆畫數字（如 4、5、10），於尚未開始的筆畫起點顯示柔和序號圓標
    private func drawStrokeStartNumbers(in sq: CGRect) {
        guard engine.sampledStrokes.count > 1 else { return }

        for (idx, points) in engine.sampledStrokes.enumerated() {
            guard let start = points.first,
                  !engine.completedStrokeIndices.contains(idx),
                  idx != engine.currentStrokeIndex else { continue }

            let center = toViewPoint(start)
            let radius = sq.width * 0.036
            let badgeRect = CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            )

            let circle = UIBezierPath(ovalIn: badgeRect)
            UIColor.white.withAlphaComponent(0.95).setFill()
            circle.fill()
            UIColor(red: 0.58, green: 0.70, blue: 0.84, alpha: 0.9).setStroke()
            circle.lineWidth = 2.0
            circle.stroke()

            let label = "\(idx + 1)" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.roundedSystemFont(ofSize: radius * 1.15, weight: .bold),
                .foregroundColor: UIColor(red: 0.35, green: 0.48, blue: 0.62, alpha: 1.0)
            ]
            let textSize = label.size(withAttributes: attrs)
            label.draw(
                at: CGPoint(x: center.x - textSize.width * 0.5, y: center.y - textSize.height * 0.5),
                withAttributes: attrs
            )
        }
    }

    /// 繪製明顯且溫和的閃爍脈動光點（Pulse Dot），視覺引導起點與目前位置
    private func drawPulseGuideDot(in sq: CGRect, context: CGContext) {
        guard let normalizedTarget = engine.targetPulsePoint else { return }
        let center = toViewPoint(normalizedTarget)

        let pulseWave = (sin(animationPhase * 2.4) + 1.0) * 0.5 // 0...1
        let baseRadius = sq.width * 0.048
        let haloRadius = baseRadius * (1.25 + 0.55 * pulseWave)

        context.saveGState()

        // 若剛觸發溫和引導，顯示額外擴散光環吸引注意力（絕不使用紅叉）
        if guidanceHighlightAlpha > 0.01 {
            let rippleRadius = baseRadius * (1.6 + (1.0 - guidanceHighlightAlpha) * 1.6)
            let rippleRect = CGRect(
                x: center.x - rippleRadius,
                y: center.y - rippleRadius,
                width: rippleRadius * 2,
                height: rippleRadius * 2
            )
            let ripple = UIBezierPath(ovalIn: rippleRect)
            UIColor(red: 1.00, green: 0.68, blue: 0.22, alpha: guidanceHighlightAlpha * 0.45).setStroke()
            ripple.lineWidth = 6
            ripple.stroke()
        }

        // 外層脈動光暈
        let haloRect = CGRect(
            x: center.x - haloRadius,
            y: center.y - haloRadius,
            width: haloRadius * 2,
            height: haloRadius * 2
        )
        UIColor(red: 1.00, green: 0.62, blue: 0.26, alpha: 0.28 * (1.1 - pulseWave * 0.5)).setFill()
        UIBezierPath(ovalIn: haloRect).fill()

        // 核心暖橘光點
        let coreRect = CGRect(
            x: center.x - baseRadius,
            y: center.y - baseRadius,
            width: baseRadius * 2,
            height: baseRadius * 2
        )
        UIColor(red: 1.00, green: 0.62, blue: 0.26, alpha: 0.96).setFill()
        UIBezierPath(ovalIn: coreRect).fill()

        // 內層純白高光點
        let innerRadius = baseRadius * 0.42
        let innerRect = CGRect(
            x: center.x - innerRadius,
            y: center.y - innerRadius,
            width: innerRadius * 2,
            height: innerRadius * 2
        )
        UIColor.white.setFill()
        UIBezierPath(ovalIn: innerRect).fill()

        context.restoreGState()
    }

    private func makeBezierPath(fromNormalized points: [CGPoint]) -> UIBezierPath {
        let path = UIBezierPath()
        guard let first = points.first else { return path }
        path.move(to: toViewPoint(first))
        for pt in points.dropFirst() {
            path.addLine(to: toViewPoint(pt))
        }
        return path
    }
}

private extension UIFont {
    static func roundedSystemFont(ofSize size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let system = UIFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = system.fontDescriptor.withDesign(.rounded) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return system
    }
}
