import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    private struct Page {
        let expression: String
        let headline: String
        let accent: String
        let body: String
        let swappable: String?
        let colorName: String
        let isIntro: Bool
        let isClosing: Bool
    }

    private let pages: [Page] = [
        Page(expression: "grin", headline: "", accent: "",
             body: "", swappable: nil, colorName: "coral", isIntro: true, isClosing: false),
        Page(expression: "star", headline: "一起过", accent: "日子",
             body: "记下重要日子、按天安排计划。小橙替你数着倒计时，也替你盖好章。",
             swappable: "换成你的纪念日、作息和颜色。", colorName: "coral",
             isIntro: false, isClosing: false),
        Page(expression: "confused", headline: "一起做", accent: "决定",
             body: "拿不定主意时，把选项交给小橙，结果会好好留在这里。",
             swappable: "换成你常纠结的事，和你的口头禅。", colorName: "apricot",
             isIntro: false, isClosing: false),
        Page(expression: "joytears", headline: "一起", accent: "跑步",
             body: "现在只陪你跑 10 公里：配速、PB、节奏与小勋章，全部只保存在本机。",
             swappable: "换成 5K、半马、骑行，或任何你想专注的一件事。", colorName: "lavender",
             isIntro: false, isClosing: false),
        Page(expression: "wink", headline: "为你", accent: "重做",
             body: "名字、形象、配色、页面与口吻，都可以换成你的。这份样例完全离线，数据只留在你自己的手机里。",
             swappable: nil, colorName: "moss", isIntro: false, isClosing: true)
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("跳过") { finish() }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Palette.secondary)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 24)

            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                    pageView(item, index: index)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            VStack(spacing: 20) {
                HStack(spacing: 8) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        Capsule()
                            .fill(page == index ? Palette.text : Palette.line)
                            .frame(width: page == index ? 22 : 7, height: 7)
                            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: page)
                    }
                }
                Button {
                    Haptics.light()
                    if page < pages.count - 1 {
                        withAnimation { page += 1 }
                    } else {
                        finish()
                    }
                } label: {
                    Text(page < pages.count - 1 ? "下一步" : "开始使用")
                        .font(AppFont.round(18))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Palette.hero)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .buttonStyle(.plain)
                Text(page == pages.count - 1
                     ? "想定制一份，可通过商店的开发者支持渠道联系"
                     : "不联网 · 不登录 · 小橙只住在你的手机里")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 34)
        }
        .background(Palette.background.ignoresSafeArea())
    }

    private func pageView(_ item: Page, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            VStack(alignment: .leading, spacing: 18) {
                if item.isIntro {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Text("嗨，我是小橙，你的搭子")
                                .font(AppFont.playful(24))
                                .foregroundStyle(Palette.color("coral"))
                            AccentDots()
                        }
                        Text("一起过日子，一起决定，一起跑步。")
                            .font(AppFont.round(15))
                            .foregroundStyle(Palette.secondary)
                    }
                }

                ExpressionView(expression: Expression(rawValue: item.expression) ?? .grin, size: 92)
                    .frame(width: 104, height: 104)
                    .background(Palette.color(item.colorName).opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    .stickerTape(tapeAccent(index))

                if !item.headline.isEmpty {
                    (
                        Text(item.headline).foregroundStyle(Palette.text)
                        + Text(item.accent).foregroundStyle(titleAccent(index))
                    )
                    .font(AppFont.round(32))
                }

                if item.isIntro {
                    Text("这是一份可以为你重做的私人 App 样例。")
                        .font(.system(size: 15))
                        .lineSpacing(4)
                        .foregroundStyle(Palette.secondary)
                } else {
                    Text(item.body)
                        .font(.system(size: 15))
                        .lineSpacing(4)
                        .foregroundStyle(Palette.secondary)
                }

                if let swappable = item.swappable {
                    HStack(alignment: .top, spacing: 7) {
                        DoodleStarView(color: Palette.complement, size: 13)
                        Text(swappable)
                            .font(.system(size: 13))
                            .lineSpacing(3)
                            .foregroundStyle(Palette.complement)
                    }
                    .padding(.top, 2)
                }

                if item.isClosing {
                    HStack(spacing: 6) {
                        DoodleStarView(color: Palette.color("coral"), size: 10)
                        Text("私人定制样例 · 仅保存在本机")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.secondary)
                    }
                    .padding(.top, 2)
                }
            }
            .padding(.horizontal, 28)
            Spacer()
        }
    }

    private func titleAccent(_ index: Int) -> Color {
        switch index {
        case 1: return Palette.color("coral")
        case 2: return Palette.color("apricot")
        case 3: return Palette.complement
        case 4: return Palette.color("moss")
        default: return Palette.color("coral")
        }
    }

    private func tapeAccent(_ index: Int) -> Color {
        (index == 1 || index == 3) ? Palette.complement : Palette.color("coral")
    }

    private func finish() {
        let metas = (try? context.fetch(FetchDescriptor<AppMeta>())) ?? []
        if let first = metas.first {
            first.hasSeenOnboarding = true
        } else {
            let meta = AppMeta(hasSeenOnboarding: true)
            context.insert(meta)
        }
        try? context.save()
        Haptics.light()
        dismiss()
    }
}
