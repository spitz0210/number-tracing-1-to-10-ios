import Foundation
import CoreGraphics

/// 筆畫片段定義（支援直線與三次貝茲曲線，座標皆為 0...1 正規化空間）
enum StrokeSegment: Sendable {
    case line(to: CGPoint)
    case cubic(control1: CGPoint, control2: CGPoint, to: CGPoint)
}

/// 單一引導筆畫的幾何定義
struct GuideStroke: Identifiable, Sendable {
    let id: Int
    let start: CGPoint
    let segments: [StrokeSegment]

    /// 依弧長均勻取樣點位，確保磁吸比對與進度計算穩定流暢
    func sampledPoints(stepDistance: CGFloat = 0.012) -> [CGPoint] {
        var rawPoints: [CGPoint] = [start]
        var current = start

        for segment in segments {
            switch segment {
            case .line(let end):
                let steps = 40
                for i in 1...steps {
                    let t = CGFloat(i) / CGFloat(steps)
                    rawPoints.append(CGPoint(
                        x: current.x + (end.x - current.x) * t,
                        y: current.y + (end.y - current.y) * t
                    ))
                }
                current = end

            case .cubic(let c1, let c2, let end):
                let steps = 60
                for i in 1...steps {
                    let t = CGFloat(i) / CGFloat(steps)
                    rawPoints.append(Self.cubicPoint(p0: current, p1: c1, p2: c2, p3: end, t: t))
                }
                current = end
            }
        }

        return Self.resampleByArcLength(rawPoints, stepDistance: max(stepDistance, 0.004))
    }

    private static func cubicPoint(
        p0: CGPoint,
        p1: CGPoint,
        p2: CGPoint,
        p3: CGPoint,
        t: CGFloat
    ) -> CGPoint {
        let u = 1 - t
        let tt = t * t
        let uu = u * u
        let uuu = uu * u
        let ttt = tt * t

        let x = uuu * p0.x + 3 * uu * t * p1.x + 3 * u * tt * p2.x + ttt * p3.x
        let y = uuu * p0.y + 3 * uu * t * p1.y + 3 * u * tt * p2.y + ttt * p3.y
        return CGPoint(x: x, y: y)
    }

    private static func resampleByArcLength(_ points: [CGPoint], stepDistance: CGFloat) -> [CGPoint] {
        guard points.count >= 2 else { return points }

        var cumulative: [CGFloat] = [0]
        for i in 1..<points.count {
            let d = hypot(points[i].x - points[i - 1].x, points[i].y - points[i - 1].y)
            cumulative.append(cumulative[i - 1] + d)
        }

        guard let totalLength = cumulative.last, totalLength > 0.0001 else {
            return points
        }

        let sampleCount = max(12, Int(ceil(totalLength / stepDistance)))
        var result: [CGPoint] = []
        result.reserveCapacity(sampleCount + 1)

        var segmentIndex = 0
        for i in 0...sampleCount {
            let targetDist = (CGFloat(i) / CGFloat(sampleCount)) * totalLength
            while segmentIndex < cumulative.count - 2 && cumulative[segmentIndex + 1] < targetDist {
                segmentIndex += 1
            }

            let d0 = cumulative[segmentIndex]
            let d1 = cumulative[segmentIndex + 1]
            let span = max(d1 - d0, 0.00001)
            let ratio = max(0, min(1, (targetDist - d0) / span))

            let a = points[segmentIndex]
            let b = points[segmentIndex + 1]
            result.append(CGPoint(
                x: a.x + (b.x - a.x) * ratio,
                y: a.y + (b.y - a.y) * ratio
            ))
        }
        return result
    }
}

/// 數字 1 至 10 的完整引導筆順資料庫
enum NumberStrokeLibrary {
    static func strokes(for number: Int) -> [GuideStroke] {
        switch number {
        case 1:
            return [
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.50, y: 0.16),
                    segments: [
                        .line(to: CGPoint(x: 0.50, y: 0.84))
                    ]
                )
            ]

        case 2:
            return [
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.28, y: 0.31),
                    segments: [
                        .cubic(
                            control1: CGPoint(x: 0.30, y: 0.12),
                            control2: CGPoint(x: 0.72, y: 0.12),
                            to: CGPoint(x: 0.71, y: 0.32)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.70, y: 0.49),
                            control2: CGPoint(x: 0.44, y: 0.64),
                            to: CGPoint(x: 0.26, y: 0.83)
                        ),
                        .line(to: CGPoint(x: 0.75, y: 0.83))
                    ]
                )
            ]

        case 3:
            return [
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.29, y: 0.26),
                    segments: [
                        .cubic(
                            control1: CGPoint(x: 0.36, y: 0.13),
                            control2: CGPoint(x: 0.72, y: 0.14),
                            to: CGPoint(x: 0.70, y: 0.32)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.69, y: 0.43),
                            control2: CGPoint(x: 0.56, y: 0.48),
                            to: CGPoint(x: 0.43, y: 0.49)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.62, y: 0.49),
                            control2: CGPoint(x: 0.74, y: 0.58),
                            to: CGPoint(x: 0.72, y: 0.70)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.70, y: 0.86),
                            control2: CGPoint(x: 0.36, y: 0.87),
                            to: CGPoint(x: 0.27, y: 0.74)
                        )
                    ]
                )
            ]

        case 4:
            return [
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.58, y: 0.17),
                    segments: [
                        .line(to: CGPoint(x: 0.24, y: 0.62)),
                        .line(to: CGPoint(x: 0.77, y: 0.62))
                    ]
                ),
                GuideStroke(
                    id: 2,
                    start: CGPoint(x: 0.59, y: 0.17),
                    segments: [
                        .line(to: CGPoint(x: 0.59, y: 0.84))
                    ]
                )
            ]

        case 5:
            return [
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.33, y: 0.18),
                    segments: [
                        .line(to: CGPoint(x: 0.30, y: 0.48)),
                        .cubic(
                            control1: CGPoint(x: 0.42, y: 0.40),
                            control2: CGPoint(x: 0.73, y: 0.45),
                            to: CGPoint(x: 0.72, y: 0.65)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.71, y: 0.85),
                            control2: CGPoint(x: 0.39, y: 0.88),
                            to: CGPoint(x: 0.27, y: 0.75)
                        )
                    ]
                ),
                GuideStroke(
                    id: 2,
                    start: CGPoint(x: 0.33, y: 0.18),
                    segments: [
                        .line(to: CGPoint(x: 0.71, y: 0.18))
                    ]
                )
            ]

        case 6:
            return [
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.66, y: 0.21),
                    segments: [
                        .cubic(
                            control1: CGPoint(x: 0.50, y: 0.11),
                            control2: CGPoint(x: 0.27, y: 0.28),
                            to: CGPoint(x: 0.27, y: 0.60)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.27, y: 0.87),
                            control2: CGPoint(x: 0.73, y: 0.89),
                            to: CGPoint(x: 0.73, y: 0.64)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.73, y: 0.44),
                            control2: CGPoint(x: 0.37, y: 0.43),
                            to: CGPoint(x: 0.29, y: 0.59)
                        )
                    ]
                )
            ]

        case 7:
            return [
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.26, y: 0.18),
                    segments: [
                        .line(to: CGPoint(x: 0.74, y: 0.18)),
                        .line(to: CGPoint(x: 0.40, y: 0.84))
                    ]
                )
            ]

        case 8:
            return [
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.62, y: 0.21),
                    segments: [
                        .cubic(
                            control1: CGPoint(x: 0.49, y: 0.12),
                            control2: CGPoint(x: 0.28, y: 0.20),
                            to: CGPoint(x: 0.32, y: 0.34)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.36, y: 0.47),
                            control2: CGPoint(x: 0.72, y: 0.51),
                            to: CGPoint(x: 0.72, y: 0.69)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.72, y: 0.88),
                            control2: CGPoint(x: 0.28, y: 0.88),
                            to: CGPoint(x: 0.28, y: 0.69)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.28, y: 0.51),
                            control2: CGPoint(x: 0.68, y: 0.46),
                            to: CGPoint(x: 0.68, y: 0.31)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.68, y: 0.24),
                            control2: CGPoint(x: 0.65, y: 0.22),
                            to: CGPoint(x: 0.60, y: 0.20)
                        )
                    ]
                )
            ]

        case 9:
            return [
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.69, y: 0.35),
                    segments: [
                        .cubic(
                            control1: CGPoint(x: 0.69, y: 0.13),
                            control2: CGPoint(x: 0.28, y: 0.13),
                            to: CGPoint(x: 0.28, y: 0.35)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.28, y: 0.55),
                            control2: CGPoint(x: 0.66, y: 0.56),
                            to: CGPoint(x: 0.69, y: 0.35)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.69, y: 0.54),
                            control2: CGPoint(x: 0.67, y: 0.72),
                            to: CGPoint(x: 0.64, y: 0.84)
                        )
                    ]
                )
            ]

        case 10:
            return [
                // 數字「1」
                GuideStroke(
                    id: 1,
                    start: CGPoint(x: 0.23, y: 0.19),
                    segments: [
                        .line(to: CGPoint(x: 0.23, y: 0.81))
                    ]
                ),
                // 數字「0」
                GuideStroke(
                    id: 2,
                    start: CGPoint(x: 0.65, y: 0.19),
                    segments: [
                        .cubic(
                            control1: CGPoint(x: 0.44, y: 0.19),
                            control2: CGPoint(x: 0.44, y: 0.81),
                            to: CGPoint(x: 0.65, y: 0.81)
                        ),
                        .cubic(
                            control1: CGPoint(x: 0.86, y: 0.81),
                            control2: CGPoint(x: 0.86, y: 0.19),
                            to: CGPoint(x: 0.65, y: 0.19)
                        )
                    ]
                )
            ]

        default:
            return strokes(for: 1)
        }
    }
}
