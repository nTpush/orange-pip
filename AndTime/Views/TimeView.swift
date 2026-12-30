import SwiftUI
import SwiftData

struct TimeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TimeEvent.date) private var events: [TimeEvent]
    @Query private var capsules: [TimeCapsule]
    @Query private var metaItems: [AppMeta]
    @Query(sort: \RunRecord.date, order: .reverse) private var runs: [RunRecord]
    @AppStorage(RunKit.goalKey) private var runGoal = RunKit.defaultGoal

    /// 从首页横幅一键切到「奔跑」页
    var onOpenRun: (() -> Void)? = nil

    @State private var showAdd = false
    @State private var editing: TimeEvent?
    @State private var showSettings = false
    @State private var showCapsules = false
    @State private var showYearCard = false

    private var todayEvents: [TimeEvent] { events.filter { $0.daysFromToday == 0 } }
    private var futureEvents: [TimeEvent] { events.filter { $0.daysFromToday > 0 } }
    private var pastEvents: [TimeEvent] { events.filter { $0.daysFromToday < 0 }.reversed() }
    private var pinnedEvent: TimeEvent? { events.first { $0.isPinned } }
    private var recordedDays: Int {
        guard let first = metaItems.first else { return 1 }
        return max(1, DateKit.daysBetween(first.firstLaunchDate, Date()) + 1)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                dateHeader
                if events.isEmpty {
                    emptyHome
                } else {
                    if let pin = pinnedEvent {
                        hero(pin)
                    } else {
                        pinPrompt
                    }
                    overview
                    groupSection(title: "今日", items: todayEvents, emptyText: "今天小橙还没记下什么")
                    groupSection(title: "将来", items: futureEvents, emptyText: "还没有要盼的日子")
                    groupSection(title: "过去", items: pastEvents, emptyText: "还没有回看的日子")
                }
                featureCards
                footer
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("日子")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 8) {
                    Button { showSettings = true } label: {
                        ExpressionView(expression: .grin, size: 27)
                            .frame(width: 32, height: 32)
                            .background(Palette.surface)
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("设置")
                    Button {
                        Haptics.light()
                        requestAdd()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(Palette.hero)
                            .clipShape(Circle())
                    }
                }
            }
        }
        .sheet(isPresented: $showAdd) { EventEditSheet(event: nil) }
        .sheet(isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            if let item = editing { EventEditSheet(event: item) }
        }
        .sheet(isPresented: $showCapsules) { CapsuleView() }
        .sheet(isPresented: $showYearCard) { YearCardView() }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }

    private func requestAdd() {
        SampleGate.shared.request(in: context) { showAdd = true }
    }

    private var dateHeader: some View {
        let md = DateKit.monthDay(Date())
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                (
                    Text(md.dropLast()).foregroundStyle(Palette.text)
                    + Text(md.suffix(1)).foregroundStyle(Palette.color("coral"))
                )
                .font(AppFont.round(34))
                Text("周\(DateKit.weekday(Date()))")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Palette.secondary)
                Spacer()
                AccentDots()
                if let term = DateKit.solarTerm(Date()) {
                    Text(term)
                        .font(AppFont.round(13))
                        .foregroundStyle(Palette.color("coral"))
                        .padding(.horizontal, 11).padding(.vertical, 5)
                        .background(Palette.color("coral").opacity(0.12))
                        .clipShape(Capsule())
                }
            }
            Text("\(DateKit.year(Date())) 年")
                .font(.system(size: 12))
                .foregroundStyle(Palette.secondary)
        }
        .padding(.top, 4)
    }

    private var emptyHome: some View {
        VStack(alignment: .leading, spacing: 16) {
            ExpressionView(expression: .shy, size: 66)
                .frame(width: 76, height: 76)
                .background(Palette.color("coral").opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            Text("还没有日子")
                .font(AppFont.round(24))
                .foregroundStyle(Palette.text)
            Text("告诉我一个重要的日子，小橙帮你数着倒计时。")
                .font(.system(size: 13))
                .lineSpacing(3)
                .foregroundStyle(Palette.secondary)
            Button {
                Haptics.light()
                requestAdd()
            } label: {
                Text("记下第一个日子")
                    .font(AppFont.round(15))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20).padding(.vertical, 11)
                    .background(Palette.hero)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard(padding: 22)
        .stickerTape(Palette.color("coral"))
    }

    private var pinPrompt: some View {
        Button {
            Haptics.light()
            requestAdd()
        } label: {
            HStack(spacing: 12) {
                ExpressionBadge(expression: .shy, tint: Palette.color("apricot"), size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text("把一个日子放在最上面")
                        .font(AppFont.round(17))
                        .foregroundStyle(Palette.text)
                    Text("小橙会在首页替你数着")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.secondary)
            }
            .softCard(padding: 16)
        }
        .buttonStyle(.plain)
    }

    private func hero(_ event: TimeEvent) -> some View {
        let c = Palette.color(event.colorName)
        let days = event.daysFromToday
        return Button {
            Haptics.light()
            editing = event
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    HStack(spacing: 5) {
                        DoodleStarView(color: Palette.color("apricot"), size: 12)
                        Text("置顶")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.heroText.opacity(0.7))
                    }
                    Spacer()
                    DoodleStarView(color: c, size: 22)
                }
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(abs(days))")
                        .font(AppFont.round(68))
                        .foregroundStyle(Palette.heroText)
                        .monospacedDigit()
                    Text(days >= 0 ? (days == 0 ? "就是今天" : "天后") : "天前")
                        .font(AppFont.round(17))
                        .foregroundStyle(Palette.color("apricot"))
                }
                Text(event.title)
                    .font(AppFont.round(23))
                    .foregroundStyle(Palette.heroText)
                HStack {
                    Text(DateKit.cnDate(event.date))
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.heroText.opacity(0.55))
                    Spacer()
                    AccentDots(color: Palette.complementSoft)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(22)
            .background {
                ZStack {
                    Palette.hero
                    GeometryReader { geo in
                        Image("hero_bg")
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }
                    // 左侧压暗，保证奶白数字在照片上仍然清晰
                    LinearGradient(
                        stops: [
                            .init(color: Color(hex: 0x150E0A).opacity(0.62), location: 0.0),
                            .init(color: Color(hex: 0x150E0A).opacity(0.34), location: 0.46),
                            .init(color: Color(hex: 0x150E0A).opacity(0.0), location: 0.80)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
            }
            .shadow(color: Color(hex: 0x5A4632, alpha: 0.16), radius: 18, x: 0, y: 8)
        }
        .buttonStyle(.plain)
    }

    private var overview: some View {
        HStack(spacing: 0) {
            overviewCell(value: "\(todayEvents.count)", label: "今日")
            Divider().frame(height: 34)
            overviewCell(value: "\(futureEvents.count)", label: "将来")
            Divider().frame(height: 34)
            overviewCell(value: "\(pastEvents.count)", label: "过去")
        }
        .softCard(padding: 14)
    }

    private func overviewCell(value: String, label: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(AppFont.round(23))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Palette.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func groupSection(title: String, items: [TimeEvent], emptyText: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(title)
                    .font(AppFont.round(16))
                    .foregroundStyle(Palette.text)
                Text("\(items.count)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(sectionAccent(for: title))
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(sectionAccent(for: title).opacity(0.14))
                    .clipShape(Capsule())
                Spacer()
            }
            VStack(spacing: 0) {
                if items.isEmpty {
                    HStack(spacing: 10) {
                        ExpressionView(expression: emptyExpression(for: title), size: 28)
                        Text(emptyText)
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.secondary)
                        Spacer()
                        Button("添加") { requestAdd() }
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Palette.color("ink"))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 13)
                } else {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        eventRow(item)
                        if index < items.count - 1 {
                            Divider().padding(.leading, 66)
                        }
                    }
                }
            }
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Palette.line.opacity(0.75), lineWidth: 0.5)
            }
        }
    }

    private func sectionAccent(for title: String) -> Color {
        switch title {
        case "今日": return Palette.color("apricot")
        case "将来": return Palette.complement
        default: return Palette.color("coral")
        }
    }

    private func emptyExpression(for title: String) -> Expression {
        switch title {
        case "今日": return .dull
        case "将来": return .shy
        default: return .joytears
        }
    }

    private func eventRow(_ event: TimeEvent) -> some View {
        let c = Palette.color(event.colorName)
        let days = event.daysFromToday
        return Button {
            Haptics.light()
            editing = event
        } label: {
            HStack(spacing: 12) {
                TextSticker(text: String(event.title.prefix(1)), tint: c, size: 36)
                VStack(alignment: .leading, spacing: 3) {
                    Text(event.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Palette.text)
                        .lineLimit(1)
                    Text(DateKit.shortDate(event.date))
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.secondary)
                }
                Spacer()
                Text(days == 0 ? "今天" : (days > 0 ? "还有 \(days) 天" : "已过 \(abs(days)) 天"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(c)
                    .monospacedDigit()
            }
            .padding(.horizontal, 14).padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var featureCards: some View {
        VStack(spacing: 12) {
            if let onOpenRun {
                runBannerView(action: onOpenRun)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                featureCard(expression: .shy, color: "lavender", tape: Palette.color("coral"),
                            title: "时间胶囊",
                            subtitle: "封存 \(capsules.filter { !$0.isUnlocked }.count) 封，到期再拆") {
                    showCapsules = true
                }
                featureCard(expression: .star, color: "moss", tape: Palette.complement,
                            title: "年度色卡",
                            subtitle: "和小橙一起的第 \(recordedDays) 天") {
                    showYearCard = true
                }
            }
        }
    }

    private func runBannerView(action: @escaping () -> Void) -> some View {
        let tenK = runs.filter(RunKit.isTenK)
        let best = tenK.min { $0.durationSeconds < $1.durationSeconds }
        let achieved = best.map { $0.durationSeconds <= runGoal } ?? false
        let subtitle: String = {
            guard let best else { return "和小橙跑完第一个 10 公里" }
            let tier = RunKit.tier(for: best.durationSeconds).name
            return "PB \(RunKit.clock(best.durationSeconds)) · \(tier) · 目标 \(RunKit.clock(runGoal))\(achieved ? " 已达成" : "")"
        }()
        return Button {
            Haptics.light()
            action()
        } label: {
            HStack(spacing: 12) {
                VStack(spacing: -3) {
                    Text("10").font(AppFont.round(22))
                    Text("KM").font(AppFont.round(10))
                }
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(LinearGradient(colors: [Palette.color("coral"), Palette.color("apricot")],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("10K 奔跑")
                            .font(AppFont.round(17))
                            .foregroundStyle(Palette.text)
                        Text("专属")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color(hex: 0x5E90AE))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Palette.complement.opacity(0.16))
                            .clipShape(Capsule())
                    }
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.secondary)
            }
            .softCard(padding: 14)
            .stickerTape(Palette.complement)
        }
        .buttonStyle(.plain)
    }

    private func featureCard(expression: Expression, color: String, tape: Color, title: String, subtitle: String,
                             action: @escaping () -> Void) -> some View {
        Button {
            Haptics.light()
            action()
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                ExpressionBadge(expression: expression, tint: Palette.color(color), size: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(AppFont.round(17))
                        .foregroundStyle(Palette.text)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .softCard(padding: 16)
            .stickerTape(tape)
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        Text("小橙只住在你的手机里 · 不联网")
            .font(.system(size: 11))
            .foregroundStyle(Palette.secondary.opacity(0.8))
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
    }
}
