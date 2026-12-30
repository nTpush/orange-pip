import SwiftUI
import UIKit

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

enum Palette {
    static let background = Color(hex: 0xFBF7F1)
    static let surface = Color(hex: 0xFFFDF9)
    static let subtle = Color(hex: 0xF3ECE2)
    static let text = Color(hex: 0x2E2A26)
    static let secondary = Color(hex: 0x8A8177)
    static let line = Color(hex: 0xEDE4D8)
    static let hero = Color(hex: 0x3B322B)
    static let heroText = Color(hex: 0xFFF9F0)
    /// 暖橙/珊瑚的补色：晴蓝，只作少量点缀
    static let complement = Color(hex: 0x74A4C0)
    static let complementSoft = Color(hex: 0xA8C8DC)

    static let named: [String: Color] = [
        "ink": Color(hex: 0x4E5D78),
        "mist": Color(hex: 0x9A86B0),
        "apricot": Color(hex: 0xE0A56C),
        "moss": Color(hex: 0x7BA383),
        "coral": Color(hex: 0xDF8578),
        "sky": Color(hex: 0x74A4C0),
        "rose": Color(hex: 0xCD92A2),
        "sand": Color(hex: 0xC0A57F),
        "peach": Color(hex: 0xE8A88E),
        "lavender": Color(hex: 0xA996CE),
        "butter": Color(hex: 0xDFB96A),
        "teal": Color(hex: 0x6FA8A0)
    ]

    static let order = ["coral", "apricot", "butter", "moss", "teal", "sky",
                        "ink", "lavender", "mist", "rose", "peach", "sand"]

    static func color(_ name: String) -> Color { named[name] ?? named["ink"]! }
    static func label(_ name: String) -> String {
        ["ink": "暖靛", "mist": "雾紫", "apricot": "暖杏", "moss": "苔绿",
         "coral": "珊瑚", "sky": "晴蓝", "rose": "豆沙", "sand": "浅棕",
         "peach": "蜜桃", "lavender": "薰衣草", "butter": "奶油黄", "teal": "青瓷"][name] ?? "暖靛"
    }
}

/// 40 款已在 iOS 18.6 符号表核对过的 SF Symbols，每款自带默认暖色
let iconCatalog: [(String, String)] = [
    ("heart.fill", "coral"), ("birthday.cake.fill", "rose"), ("gift.fill", "coral"),
    ("balloon.fill", "peach"), ("sparkles", "lavender"),
    ("star.fill", "butter"), ("sun.max.fill", "apricot"), ("moon.stars.fill", "mist"),
    ("paperplane.fill", "sky"), ("airplane", "sky"), ("car.fill", "teal"),
    ("bicycle", "moss"), ("house.fill", "peach"), ("key.fill", "sand"),
    ("briefcase.fill", "ink"), ("graduationcap.fill", "ink"),
    ("book.fill", "ink"), ("book.closed.fill", "sand"),
    ("square.and.pencil", "ink"), ("paintbrush.fill", "lavender"),
    ("camera.fill", "sand"), ("photo.fill", "teal"), ("music.note", "rose"),
    ("theatermasks.fill", "mist"), ("popcorn.fill", "butter"),
    ("cup.and.saucer.fill", "sand"), ("wineglass.fill", "rose"),
    ("leaf.fill", "moss"), ("tree.fill", "moss"), ("pawprint.fill", "peach"),
    ("dog.fill", "sand"), ("cat.fill", "apricot"), ("flame.fill", "coral"),
    ("umbrella.fill", "sky"), ("cloud.rain.fill", "sky"),
    ("tennisball.fill", "moss"), ("figure.run", "moss"),
    ("bell.fill", "lavender"), ("alarm.fill", "coral"),
    ("bubble.left.and.bubble.right.fill", "mist")
]

enum AppFont {
    /// 霞鹜文楷子集化改名版（SIL OFL 1.1，内嵌离线），正文与标题
    static let roundName = "PipWenKai-Regular"
    /// 同族 Medium 字重，仅用于少量点缀短句
    static let playfulName = "PipWenKai-Medium"

    static func round(_ size: CGFloat) -> Font { .custom(roundName, size: size) }
    static func playful(_ size: CGFloat) -> Font { .custom(playfulName, size: size) }
}

struct SoftCard: ViewModifier {
    var padding: CGFloat = 18
    var radius: CGFloat = 24
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Palette.line.opacity(0.75), lineWidth: 0.5)
            }
            .shadow(color: Color(hex: 0x6B543C, alpha: 0.06), radius: 12, x: 0, y: 4)
    }
}

/// 卡片顶部的小胶带，给界面加一点手账贴纸感
struct StickerTape: ViewModifier {
    var color: Color
    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(color.opacity(0.45))
                .frame(width: 46, height: 11)
                .rotationEffect(.degrees(-4))
                .offset(y: -5)
                .allowsHitTesting(false)
        }
    }
}

extension View {
    func softCard(padding: CGFloat = 18, radius: CGFloat = 24) -> some View {
        modifier(SoftCard(padding: padding, radius: radius))
    }
    func stickerTape(_ color: Color) -> some View {
        modifier(StickerTape(color: color))
    }
}

/// 冷暖呼应的小圆点，给卡片/表情加一点点补色
struct AccentDots: View {
    var color: Color = Palette.complement
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Circle().fill(Palette.color("coral").opacity(0.8)).frame(width: 4, height: 4)
        }
        .allowsHitTesting(false)
    }
}

/// 手绘四角星：替代装饰性的 SF Symbol，比系统图标更贴手账气质
struct DoodleStar: Shape {
    func path(in rect: CGRect) -> Path {
        let cx = rect.midX, cy = rect.midY
        let r = min(rect.width, rect.height) / 2
        let inner = r * 0.28
        var p = Path()
        p.move(to: CGPoint(x: cx, y: cy - r))
        p.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx + inner, y: cy - inner))
        p.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx + inner, y: cy + inner))
        p.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx - inner, y: cy + inner))
        p.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx - inner, y: cy - inner))
        p.closeSubpath()
        return p
    }
}

struct DoodleStarView: View {
    var color: Color = Palette.color("apricot")
    var size: CGFloat = 16
    var body: some View {
        DoodleStar()
            .fill(color)
            .frame(width: size, height: size)
            .rotationEffect(.degrees(-8))
            .allowsHitTesting(false)
    }
}

/// 表情贴纸：圆角色块 + 橙子表情，替代原先功能卡/列表里的系统图标块
struct ExpressionBadge: View {
    var expression: Expression
    var tint: Color = Palette.color("coral")
    var size: CGFloat = 40
    var body: some View {
        ExpressionView(expression: expression, size: size * 0.78)
            .frame(width: size, height: size)
            .background(tint.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

/// 文字贴纸：用标题首字或里程数替代事件/跑步记录里的系统图标
struct TextSticker: View {
    var text: String
    var tint: Color
    var size: CGFloat = 36
    var body: some View {
        Text(text)
            .font(AppFont.round(size * 0.42))
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .frame(width: size, height: size)
            .background(tint.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

enum Keyboard {
    /// 收起当前正在输入的键盘
    static func dismiss() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                        to: nil, from: nil, for: nil)
    }
}

/// 底部轻提示胶囊，表单校验与操作反馈共用（自动消失由调用方用 Task 控制）
struct ToastPill: ViewModifier {
    let message: String
    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if !message.isEmpty {
                Text(message)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Palette.text.opacity(0.85))
                    .clipShape(Capsule())
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.25), value: message)
    }
}

extension View {
    func toast(_ message: String) -> some View {
        modifier(ToastPill(message: message))
    }
}

/// 键盘上方的「完成」工具条
struct KeyboardDoneToolbar: ToolbarContent {
    let action: () -> Void
    init(action: @escaping () -> Void = { Keyboard.dismiss() }) {
        self.action = action
    }
    var body: some ToolbarContent {
        ToolbarItem(placement: .keyboard) {
            HStack {
                Spacer()
                Button("完成") { action() }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Palette.color("ink"))
            }
        }
    }
}

enum DateKit {
    static let chineseWeek = ["日", "一", "二", "三", "四", "五", "六"]

    static func key(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    static func dayStart(_ date: Date) -> Date {
        Calendar.current.startOfDay(for: date)
    }

    static func addDays(_ days: Int, to date: Date = Date()) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: dayStart(date)) ?? date
    }

    static func daysBetween(_ from: Date, _ to: Date) -> Int {
        Calendar.current.dateComponents([.day], from: dayStart(from), to: dayStart(to)).day ?? 0
    }

    static func weekday(_ date: Date) -> String {
        let idx = Calendar.current.component(.weekday, from: date)
        return chineseWeek[max(0, min(6, idx - 1))]
    }

    static func cnDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy年M月d日"
        return f.string(from: date)
    }

    static func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "M月d日"
        return f.string(from: date)
    }

    static func time(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    static func solarTerm(_ date: Date) -> String? {
        let cal = Calendar.current
        let m = cal.component(.month, from: date)
        let d = cal.component(.day, from: date)
        let table: [(Int, Int, String)] = [
            (2, 4, "立春"), (2, 19, "雨水"), (3, 5, "惊蛰"), (3, 20, "春分"),
            (4, 4, "清明"), (4, 20, "谷雨"), (5, 5, "立夏"), (5, 21, "小满"),
            (6, 5, "芒种"), (6, 21, "夏至"), (7, 7, "小暑"), (7, 22, "大暑"),
            (8, 7, "立秋"), (8, 23, "处暑"), (9, 7, "白露"), (9, 23, "秋分"),
            (10, 8, "寒露"), (10, 23, "霜降"), (11, 7, "立冬"), (11, 22, "小雪"),
            (12, 7, "大雪"), (12, 21, "冬至"), (1, 5, "小寒"), (1, 20, "大寒")
        ]
        for (tm, td, name) in table where m == tm && abs(d - td) <= 1 { return name }
        return nil
    }

    static func monthDay(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "M月d日"
        return f.string(from: date)
    }

    static func year(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy"
        return f.string(from: date)
    }
}
