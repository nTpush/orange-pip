import SwiftUI

enum Expression: String, CaseIterable {
    case shy, smug, blank, angry, cry, laugh, sad, wink, grin,
         dull, surprised, confused, sob, star, joytears, sweat

    var asset: String { "expr_\(rawValue)" }

    var caption: String {
        switch self {
        case .shy: return "期待"
        case .smug: return "得意"
        case .blank: return "发呆"
        case .angry: return "生气"
        case .cry: return "大哭"
        case .laugh: return "开心"
        case .sad: return "委屈"
        case .wink: return "调皮"
        case .grin: return "眯眼笑"
        case .dull: return "放空"
        case .surprised: return "惊讶"
        case .confused: return "疑惑"
        case .sob: return "瀑布哭"
        case .star: return "星星眼"
        case .joytears: return "笑哭啦"
        case .sweat: return "冒汗"
        }
    }

    static var random: Expression { allCases.randomElement() ?? .grin }

    static func forDays(_ days: Int) -> Expression {
        if days < 0 { return .joytears }
        if days == 0 { return .star }
        if days <= 7 { return .surprised }
        if days <= 30 { return .wink }
        return .shy
    }

    static func forProgress(_ ratio: Double) -> Expression {
        if ratio >= 1 { return .star }
        if ratio >= 0.6 { return .joytears }
        if ratio >= 0.3 { return .wink }
        if ratio > 0 { return .dull }
        return .sweat
    }
}

struct ExpressionView: View {
    let expression: Expression
    var size: CGFloat = 64

    var body: some View {
        Image(expression.asset)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityLabel(expression.caption)
    }
}
