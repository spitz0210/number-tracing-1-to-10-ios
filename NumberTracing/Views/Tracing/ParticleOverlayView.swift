import SwiftUI

/// 即時筆跡粒子特效覆蓋層（流星、星星、溫柔泡泡），不攔截觸控事件
struct ParticleOverlayView: View {
    let particles: [SparkleParticle]

    var body: some View {
        TimelineView(.animation) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, _ in
                for particle in particles {
                    let age = now - particle.createdAt
                    guard age >= 0 && age <= particle.lifetime else { continue }
                    let t = age / particle.lifetime
                    let alpha = max(0, 1.0 - t)
                    let scale = 1.0 - 0.35 * t

                    let x = particle.position.x + particle.velocity.dx * age
                    let y = particle.position.y + particle.velocity.dy * age
                    let radius = particle.size * scale

                    let color = Color(hex: particle.colorHex).opacity(alpha * 0.9)

                    switch particle.kind {
                    case .gentleBubbles:
                        let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                        context.fill(Path(ellipseIn: rect), with: .color(color.opacity(0.45)))
                        context.stroke(Path(ellipseIn: rect), with: .color(color), lineWidth: 1.5)
                        let highlight = CGRect(
                            x: x - radius * 0.45,
                            y: y - radius * 0.45,
                            width: radius * 0.4,
                            height: radius * 0.4
                        )
                        context.fill(Path(ellipseIn: highlight), with: .color(.white.opacity(alpha * 0.7)))

                    case .twinklingStars, .rainbowMeteor:
                        let starPath = makeStarPath(
                            center: CGPoint(x: x, y: y),
                            outerRadius: radius,
                            innerRadius: radius * 0.46,
                            points: 5,
                            rotation: particle.rotation + age * 1.4
                        )
                        context.fill(starPath, with: .color(color))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func makeStarPath(
        center: CGPoint,
        outerRadius: CGFloat,
        innerRadius: CGFloat,
        points: Int,
        rotation: Double
    ) -> Path {
        var path = Path()
        let angleStep = Double.pi / Double(points)
        for i in 0..<(points * 2) {
            let r = (i % 2 == 0) ? outerRadius : innerRadius
            let angle = Double(i) * angleStep + rotation - Double.pi / 2
            let pt = CGPoint(
                x: center.x + CGFloat(cos(angle)) * r,
                y: center.y + CGFloat(sin(angle)) * r
            )
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }
}
