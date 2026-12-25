import SwiftUI

/// 10 公里专属：成绩写法、成长档位、里程碑与目标配速方案。
/// 纯本地计算，不依赖网络与额外数据表。
enum RunKit {
    static let goalKey = "run10k.goalSeconds"
    static let defaultGoal = 3600          // 默认目标：破六
    static let goalRange = 2100...5400     // 可设范围 35:00 – 90:00
    static let presets = [4200, 3900, 3600, 3300, 3000, 2700, 2400]

    /// 标准 10K 成绩（旧数据里若有其它里程，不计入 PB 与里程碑）
    static func isTenK(_ run: RunRecord) -> Bool {
        abs(run.distanceKm - 10.0) < 0.05
    }

    /// 63:14 —— 10K 成绩常用写法（分:秒）
    static func clock(_ seconds: Int) -> String {
        let s = max(0, seconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    /// 6'19" —— 配速写法
    static func paceText(_ secPerKm: Double) -> String {
        let t = max(0, Int(secPerKm.rounded()))
        return String(format: "%d'%02d\"", t / 60, t % 60)
    }

    /// 1'12" —— 差值写法
    static func deltaText(_ seconds: Int) -> String {
        let s = abs(seconds)
        if s < 60 { return "\(s)\"" }
        return String(format: "%d'%02d\"", s / 60, s % 60)
    }

    static func km(_ value: Double) -> String {
        if abs(value - value.rounded()) < 0.05 { return String(format: "%.0f", value) }
        return String(format: "%.1f", value)
    }

    /// 目标时间的专属叫法
    static func goalTag(_ seconds: Int) -> String? {
        switch seconds {
        case 3600: return "破六"
        case 3300: return "破五五"
        case 3000: return "破五十"
        case 2700: return "破四五"
        case 2400: return "破四十"
        case 2100: return "破三五"
        default: return nil
        }
    }

    // MARK: - 成长档位

    struct Tier {
        let name: String
        let nextSeconds: Int?
        let nextName: String?
        let colorName: String
    }

    /// 按 10K 个人最佳划分的档位
    static func tier(for pb: Int) -> Tier {
        switch pb {
        case ..<2700: return Tier(name: "疾风跑者", nextSeconds: nil, nextName: nil, colorName: "butter")
        case ..<3000: return Tier(name: "飞快跑者", nextSeconds: 2700, nextName: "疾风", colorName: "coral")
        case ..<3300: return Tier(name: "强悍跑者", nextSeconds: 3000, nextName: "飞快", colorName: "coral")
        case ..<3600: return Tier(name: "破六跑者", nextSeconds: 3300, nextName: "强悍", colorName: "apricot")
        case ..<3900: return Tier(name: "进阶跑者", nextSeconds: 3600, nextName: "破六", colorName: "moss")
        case ..<4200: return Tier(name: "稳跑者", nextSeconds: 3900, nextName: "进阶", colorName: "teal")
        default: return Tier(name: "起跑者", nextSeconds: 4200, nextName: "稳跑", colorName: "teal")
        }
    }

    // MARK: - 配速方案

    struct PacingPhase: Identifiable {
        let id: String
        let tag: String
        let seconds: Int
        let delta: Int
        let hint: String
        let colorName: String
        let share: Double
    }

    /// 前慢后快：起跑 2K 慢 5 秒，巡航 6K 稳在目标配速，最后 2K 快 5 秒。
    /// 2×(p+5) + 6×p + 2×(p−5) = 10×p，正好等于目标成绩。
    static func pacingPlan(goal: Int) -> [PacingPhase] {
        let p = Int((Double(goal) / 10.0).rounded())
        return [
            PacingPhase(id: "start", tag: "起跑 1–2K", seconds: p + 5, delta: 5,
                        hint: "别冲，先把呼吸找顺", colorName: "apricot", share: 0.2),
            PacingPhase(id: "cruise", tag: "巡航 3–8K", seconds: p, delta: 0,
                        hint: "盯住配速，稳稳的", colorName: "coral", share: 0.6),
            PacingPhase(id: "finish", tag: "冲刺 9–10K", seconds: p - 5, delta: -5,
                        hint: "只剩 2 公里，顶住", colorName: "sky", share: 0.2)
        ]
    }

    /// 按该方案的前后半程用时
    static func splits(goal: Int) -> (first: Int, second: Int) {
        let p = Int((Double(goal) / 10.0).rounded())
        return (5 * p + 10, 5 * p - 10)
    }

    // MARK: - 里程碑

    struct RunBadge: Identifiable {
        let id: String
        let title: String
        let caption: String
        let symbol: String?
        let text: String?
        let colorName: String
        let earned: Bool
    }

    /// 按时间顺序统计：刷新 PB 的次数（不含第一次）与 10K 个人最佳
    static func pbStats(_ runs: [RunRecord]) -> (best: Int?, improvements: Int) {
        let sorted = runs.filter(isTenK).sorted { $0.date < $1.date }
        var bestSeen = Int.max
        var improvements = 0
        for r in sorted where r.durationSeconds < bestSeen {
            if bestSeen != Int.max { improvements += 1 }
            bestSeen = r.durationSeconds
        }
        return (bestSeen == Int.max ? nil : bestSeen, improvements)
    }

    static func badges(runs: [RunRecord]) -> [RunBadge] {
        let stats = pbStats(runs)
        let best = stats.best
        let count = runs.filter(isTenK).count
        let totalKm = runs.reduce(0) { $0 + $1.distanceKm }

        func under(_ limit: Int) -> Bool { best.map { $0 < limit } ?? false }

        return [
            RunBadge(id: "first", title: "首跑", caption: "和小橙跑完第一次 10K",
                     symbol: "figure.run", text: nil, colorName: "moss", earned: count >= 1),
            RunBadge(id: "sub60", title: "破六", caption: "60 分钟内跑完十公里",
                     symbol: nil, text: "60", colorName: "apricot", earned: under(3600)),
            RunBadge(id: "sub55", title: "破五五", caption: "55 分钟内跑完十公里",
                     symbol: nil, text: "55", colorName: "coral", earned: under(3300)),
            RunBadge(id: "sub50", title: "破五十", caption: "50 分钟内跑完十公里",
                     symbol: nil, text: "50", colorName: "rose", earned: under(3000)),
            RunBadge(id: "sub45", title: "破四五", caption: "45 分钟内跑完十公里",
                     symbol: nil, text: "45", colorName: "butter", earned: under(2700)),
            RunBadge(id: "ten", title: "十次", caption: "累计完成 10 次 10K",
                     symbol: nil, text: "10", colorName: "teal", earned: count >= 10),
            RunBadge(id: "hundred", title: "百公里", caption: "累计跑量达到 100 公里",
                     symbol: "map.fill", text: nil, colorName: "sky", earned: totalKm >= 100),
            RunBadge(id: "pr3", title: "进步之星", caption: "刷新个人最佳 3 次",
                     symbol: "sparkles", text: nil, colorName: "lavender", earned: stats.improvements >= 3)
        ]
    }
}
