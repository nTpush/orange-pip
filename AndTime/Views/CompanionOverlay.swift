import SwiftUI

extension Notification.Name {
    static let companionPrefsChanged = Notification.Name("companionPrefsChanged")
}

/// 全 App 常驻的淡淡雪光：错落分布、原地轻轻闪动，完全不拦截点击
struct CompanionOverlay: View {
    @AppStorage("companion.showSnow") private var showSnow = true

    var body: some View {
        Group {
            if showSnow {
                SnowSparkleView()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .companionPrefsChanged)) { _ in
            showSnow = UserDefaults.standard.bool(forKey: "companion.showSnow")
        }
    }
}

/// 低频率淡多色雪光：暖米白为主，晴蓝与淡珊瑚少量点缀，原地明暗闪动
private struct SnowSparkleView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Sparkle {
        let x: CGFloat
        let y: CGFloat
        let size: CGFloat
        let period: CGFloat
        let phase: CGFloat
        let tone: Int
        let alpha: CGFloat
        let isStar: Bool
    }

    /// 5 × 7 分层抖动取 18 个位置：错落自然，不聚堆也不成网格
    private let sparkles: [Sparkle] = {
        let slots = [0, 2, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29, 31, 33, 34]
        return slots.enumerated().map { k, slot in
            let i = CGFloat(k)
            let jx = Self.frac(sin(i * 12.9898 + 0.3) * 43758.5453)
            let jy = Self.frac(sin(i * 78.233 + 1.7) * 35731.1243)
            let jr = Self.frac(sin(i * 39.425 + 4.1) * 28461.7319)
            let ja = Self.frac(sin(i * 93.117 + 9.3) * 19573.4187)
            let col = slot % 5
            let row = slot / 5
            let tone = (k % 9 == 2 || k % 9 == 6) ? 1 : (k % 9 == 4 ? 2 : 0)
            return Sparkle(
                x: (CGFloat(col) + 0.18 + jx * 0.64) / 5,
                y: (CGFloat(row) + 0.18 + jy * 0.64) / 7,
                size: 4.0 + jr * 3.6,
                period: 3.2 + ja * 3.0,
                phase: jy * .pi * 2,
                tone: tone,
                alpha: tone == 0 ? (0.30 + ja * 0.16) : (0.26 + ja * 0.14),
                isStar: k % 3 == 0
            )
        }
    }()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let warm = Color(hex: 0xD0C3B3)
                let colors = [warm, Palette.complement, Palette.color("coral")]

                for s in sparkles {
                    let wave = 0.5 + 0.5 * sin(t * (.pi * 2 / s.period) + s.phase)
                    let twinkle = reduceMotion ? 0.75 : (0.28 + 0.72 * wave)
                    let side = s.size * (reduceMotion ? 1 : (0.88 + 0.18 * twinkle))
                    let rect = CGRect(x: s.x * size.width - side / 2,
                                      y: s.y * size.height - side / 2,
                                      width: side, height: side)
                    let path = s.isStar ? DoodleStar().path(in: rect) : Path(ellipseIn: rect)
                    context.fill(path, with: .color(colors[s.tone].opacity(s.alpha * twinkle)))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private static func frac(_ x: CGFloat) -> CGFloat { x - floor(x) }
}
