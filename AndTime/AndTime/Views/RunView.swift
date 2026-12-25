import SwiftUI
import SwiftData
import Charts

/// 10K 专属奔跑：PB 主卡、目标进度、配速趋势、节奏方案、里程碑与成绩列表。
struct RunView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \RunRecord.date, order: .reverse) private var runs: [RunRecord]
    @AppStorage(RunKit.goalKey) private var goalSeconds = RunKit.defaultGoal

    @State private var showAdd = false
    @State private var editing: RunRecord?
    @State private var showGoal = false
    @State private var pending: PBRun?
    @State private var celebrate: PBRun?

    private struct PBRun: Identifiable {
        let id = UUID()
        let record: RunRecord
        let previousBest: Int?
        let goalReached: Bool
    }

    private var tenK: [RunRecord] { runs.filter(RunKit.isTenK) }
    private var chronological: [RunRecord] { tenK.reversed() }
    private var best: RunRecord? { tenK.min { $0.durationSeconds < $1.durationSeconds } }
    private var totalKm: Double { runs.reduce(0) { $0 + $1.distanceKm } }
    private var avgPaceSeconds: Int? {
        guard !tenK.isEmpty else { return nil }
        let total = tenK.reduce(0) { $0 + $1.durationSeconds }
        return Int((Double(total) / (Double(tenK.count) * 10.0)).rounded())
    }

    /// 每条 10K 成绩相对上一次的差值（正数 = 比上次快）
    private var deltaByID: [UUID: Int] {
        var map: [UUID: Int] = [:]
        let list = chronological
        for (i, item) in list.enumerated() where i > 0 {
            map[item.id] = list[i - 1].durationSeconds - item.durationSeconds
        }
        return map
    }

    var body: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    if let best {
                        pbHero(best)
                    } else {
                        emptyHero
                    }
                    statsRow
                    if !chronological.isEmpty {
                        paceChartCard
                    }
                    pacingCard
                    badgeSection
                    recordSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Palette.background.ignoresSafeArea())

            if let c = celebrate {
                celebrationOverlay(c)
            }
        }
        .navigationTitle("奔跑")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    requestAdd()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Palette.color("coral"))
                }
            }
        }
        .sheet(isPresented: $showAdd, onDismiss: presentPending) {
            RunEditSheet(record: nil,
                         bestSeconds: best?.durationSeconds,
                         goalSeconds: goalSeconds) { saved, isPB in
                guard isPB else { return }
                pending = PBRun(record: saved,
                                previousBest: best?.durationSeconds,
                                goalReached: saved.durationSeconds <= goalSeconds)
            }
        }
        .sheet(isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } }), onDismiss: presentPending) {
            if let item = editing {
                RunEditSheet(record: item,
                             bestSeconds: bestExcluding(item),
                             goalSeconds: goalSeconds) { saved, isPB in
                    guard isPB else { return }
                    pending = PBRun(record: saved,
                                    previousBest: bestExcluding(item),
                                    goalReached: saved.durationSeconds <= goalSeconds)
                }
            }
        }
        .sheet(isPresented: $showGoal) {
            RunGoalSheet(current: goalSeconds, bestSeconds: best?.durationSeconds)
        }
    }

    // MARK: - 数据操作

    private func requestAdd() {
        SampleGate.shared.request(in: context) { showAdd = true }
    }

    private func bestExcluding(_ record: RunRecord?) -> Int? {
        tenK.filter { $0.id != record?.id }.map(\.durationSeconds).min()
    }

    private func presentPending() {
        guard let p = pending else { return }
        pending = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) {
                celebrate = p
            }
        }
    }

    private func dismissCelebration() {
        withAnimation(.easeOut(duration: 0.2)) { celebrate = nil }
    }

    // MARK: - 顶部

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Text("奔跑")
                    .font(AppFont.round(32))
                    .foregroundStyle(Palette.text)
                Text("10K 专属")
                    .font(AppFont.round(12))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Palette.color("coral"))
                    .clipShape(Capsule())
                Spacer()
                ExpressionView(expression: headerExpression, size: 34)
                AccentDots()
            }
            Text("小橙只陪你跑 10 公里 · 每一次都是完整的十公里")
                .font(.system(size: 13))
                .foregroundStyle(Palette.secondary)
        }
        .padding(.top, 6)
    }

    private var headerExpression: Expression {
        guard let best else { return .shy }
        if best.durationSeconds <= goalSeconds { return .star }
        return .grin
    }

    // MARK: - PB 主卡

    private func pbHero(_ best: RunRecord) -> some View {
        let tier = RunKit.tier(for: best.durationSeconds)
        let achieved = best.durationSeconds <= goalSeconds
        let diff = best.durationSeconds - goalSeconds
        let progress = achieved ? 1.0 : min(0.98, max(0.05, Double(goalSeconds) / Double(max(1, best.durationSeconds))))
        let tierColor = Palette.color(tier.colorName)

        return Button {
            Haptics.light()
            showGoal = true
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    HStack(spacing: 6) {
                        DoodleStarView(color: Palette.color("butter"), size: 13)
                        Text("个人最佳 · PB")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.heroText.opacity(0.72))
                    }
                    Spacer()
                    HStack(spacing: 5) {
                        Circle().fill(tierColor).frame(width: 6, height: 6)
                        Text(tier.name)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.heroText)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.12))
                    .clipShape(Capsule())
                }

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(RunKit.clock(best.durationSeconds))
                        .font(AppFont.round(58))
                        .foregroundStyle(Palette.heroText)
                        .monospacedDigit()
                    Text("10.0 km")
                        .font(AppFont.round(14))
                        .foregroundStyle(Palette.color("apricot"))
                }
                .padding(.top, 14)

                HStack(spacing: 8) {
                    Text("配速 \(best.paceText)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.heroText.opacity(0.86))
                    Text("·")
                        .foregroundStyle(Palette.heroText.opacity(0.4))
                    Text(DateKit.cnDate(best.date))
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.heroText.opacity(0.56))
                    Spacer()
                }
                .padding(.top, 4)

                goalBlock(best: best, achieved: achieved, diff: diff, progress: progress)
                    .padding(.top, 16)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack(alignment: .topTrailing) {
                    LinearGradient(colors: [Color(hex: 0x3B322B), Color(hex: 0x4A342A)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Circle()
                        .fill(Palette.color("coral").opacity(0.24))
                        .frame(width: 180, height: 180)
                        .blur(radius: 52)
                        .offset(x: 72, y: -78)
                    Circle()
                        .fill(Palette.complement.opacity(0.18))
                        .frame(width: 140, height: 140)
                        .blur(radius: 46)
                        .offset(x: -120, y: 150)
                    Text("10K")
                        .font(AppFont.round(92))
                        .foregroundStyle(Color.white.opacity(0.06))
                        .offset(x: 12, y: -4)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
            }
            .shadow(color: Color(hex: 0x5A4632, alpha: 0.18), radius: 18, x: 0, y: 8)
        }
        .buttonStyle(.plain)
    }

    private func goalBlock(best: RunRecord, achieved: Bool, diff: Int, progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("目标 \(RunKit.clock(goalSeconds))")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.heroText)
                if let tag = RunKit.goalTag(goalSeconds) {
                    Text(tag)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.color("butter"))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Palette.color("butter").opacity(0.18))
                        .clipShape(Capsule())
                }
                Spacer()
                Text(achieved ? "小橙替你开心！" : "还差 \(RunKit.deltaText(diff))")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(achieved ? Palette.color("butter") : Palette.complementSoft)
                    .monospacedDigit()
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.heroText.opacity(0.4))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Capsule()
                        .fill(LinearGradient(colors: [Palette.color("coral"), Palette.color("apricot")],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(10, geo.size.width * progress))
                }
            }
            .frame(height: 8)
            Text(achieved ? "跑进目标啦，点这里定下一档" : "目标进度 \(Int((progress * 100).rounded()))% · 点这里调整目标")
                .font(.system(size: 11))
                .foregroundStyle(Palette.heroText.opacity(0.54))
        }
        .padding(14)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var emptyHero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ExpressionView(expression: .shy, size: 54)
                    .frame(width: 64, height: 64)
                    .background(Palette.color("coral").opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text("和小橙跑第一个 10K")
                        .font(AppFont.round(22))
                        .foregroundStyle(Palette.text)
                    Text("目标 \(RunKit.clock(goalSeconds))\(RunKit.goalTag(goalSeconds).map { " · \($0)" } ?? "")")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.color("coral"))
                }
                Spacer()
            }
            Text("跑完记下时间就好，配速、目标进度和节奏方案，小橙都替你算好。")
                .font(.system(size: 13))
                .lineSpacing(3)
                .foregroundStyle(Palette.secondary)
            Button {
                requestAdd()
            } label: {
                Text("记下第一个 10K")
                    .font(AppFont.round(15))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 11)
                    .background(Palette.hero)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard(padding: 20)
        .stickerTape(Palette.color("coral"))
    }

    // MARK: - 三项数据

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCell(RunKit.km(totalKm), "一起跑过")
            statCell("\(tenK.count)", "10K 次数")
            statCell(avgPaceSeconds.map { RunKit.paceText(Double($0)) } ?? "--", "平均配速")
        }
    }

    private func statCell(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(AppFont.round(21))
                .foregroundStyle(Palette.color("coral"))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Palette.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard(padding: 14)
    }

    // MARK: - 配速趋势

    private var paceChartCard: some View {
        let goalPace = Double(goalSeconds) / 10.0
        let paces = chronological.map { Double($0.durationSeconds) / 10.0 }
        let hi = max(paces.max() ?? goalPace, goalPace) + 14
        let lo = min(paces.min() ?? goalPace, goalPace) - 16

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("配速趋势")
                        .font(AppFont.round(18))
                        .foregroundStyle(Palette.text)
                    Text("越靠上跑得越快 · 虚线是目标")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.secondary)
                }
                Spacer()
                HStack(spacing: 5) {
                    Circle().fill(Palette.color("coral")).frame(width: 7, height: 7)
                    Text("成绩").font(.system(size: 11)).foregroundStyle(Palette.secondary)
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Palette.complement)
                        .frame(width: 14, height: 2.5)
                        .padding(.leading, 4)
                    Text("目标").font(.system(size: 11)).foregroundStyle(Palette.secondary)
                }
            }

            Chart {
                RuleMark(y: .value("目标配速", -goalPace))
                    .foregroundStyle(Palette.complement)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .annotation(position: .top, alignment: .trailing, spacing: 2) {
                        Text("目标 \(RunKit.paceText(goalPace))")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color(hex: 0x5E90AE))
                            .padding(.trailing, 2)
                    }

                ForEach(chronological, id: \.id) { item in
                    let pace = Double(item.durationSeconds) / 10.0
                    LineMark(
                        x: .value("日期", DateKit.shortDate(item.date)),
                        y: .value("配速", -pace)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Palette.color("coral"))
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                    PointMark(
                        x: .value("日期", DateKit.shortDate(item.date)),
                        y: .value("配速", -pace)
                    )
                    .foregroundStyle(item.id == best?.id ? Palette.color("butter") : Palette.color("coral"))
                    .symbolSize(item.id == best?.id ? 78 : 34)
                }
            }
            .chartYScale(domain: (-hi)...(-lo))
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine().foregroundStyle(Palette.line.opacity(0.8))
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(RunKit.paceText(-v))
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.secondary)
                                .monospacedDigit()
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { value in
                    AxisValueLabel {
                        if let s = value.as(String.self) {
                            Text(s)
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.secondary)
                        }
                    }
                }
            }
            .frame(height: 180)

            HStack(spacing: 5) {
                Circle().fill(Palette.color("butter")).frame(width: 7, height: 7)
                Text("金色的小点是你的 PB")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.secondary)
            }
        }
        .softCard(padding: 16)
    }

    // MARK: - 10K 节奏方案

    private var pacingCard: some View {
        let phases = RunKit.pacingPlan(goal: goalSeconds)
        let split = RunKit.splits(goal: goalSeconds)
        let goalPace = Double(goalSeconds) / 10.0

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("为 \(RunKit.clock(goalSeconds)) 配的节奏")
                        .font(AppFont.round(18))
                        .foregroundStyle(Palette.text)
                    Text("目标配速 \(RunKit.paceText(goalPace)) /km · 前慢后快")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.secondary)
                }
                Spacer()
                Text("小橙的配速方案")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x5E90AE))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Palette.complement.opacity(0.14))
                    .clipShape(Capsule())
            }

            // 10 公里分段条：起跑 2K + 巡航 6K + 冲刺 2K
            GeometryReader { geo in
                HStack(spacing: 3) {
                    ForEach(phases) { phase in
                        Capsule()
                            .fill(Palette.color(phase.colorName))
                            .frame(width: max(8, (geo.size.width - 6) * phase.share))
                    }
                }
            }
            .frame(height: 8)

            VStack(spacing: 8) {
                ForEach(phases) { phase in
                    HStack(spacing: 10) {
                        Circle()
                            .fill(Palette.color(phase.colorName))
                            .frame(width: 9, height: 9)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(phase.tag)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(phase.hint)
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(RunKit.paceText(Double(phase.seconds)))
                                .font(AppFont.round(19))
                                .foregroundStyle(Palette.color(phase.colorName))
                                .monospacedDigit()
                            Text(phase.delta > 0 ? "比目标慢 \(phase.delta)\"" : (phase.delta < 0 ? "比目标快 \(-phase.delta)\"" : "目标配速"))
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.secondary)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Palette.background)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }

            HStack(spacing: 6) {
                DoodleStarView(color: Palette.color("coral"), size: 12)
                Text("前半程 \(RunKit.clock(split.first))，后半程 \(RunKit.clock(split.second))，后半程快 \(RunKit.deltaText(split.first - split.second))")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.secondary)
                    .monospacedDigit()
            }
        }
        .softCard(padding: 16)
    }

    // MARK: - 里程碑

    private var badgeSection: some View {
        let items = RunKit.badges(runs: runs)
        let lit = items.filter { $0.earned }.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("10K 小勋章")
                    .font(AppFont.round(18))
                    .foregroundStyle(Palette.text)
                Text("\(lit)/\(items.count)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.color("coral"))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Palette.color("coral").opacity(0.12))
                    .clipShape(Capsule())
                    .monospacedDigit()
                Spacer()
                Text("下一枚：\(nextBadge(in: items)?.title ?? "全点亮啦")")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.secondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(items) { badge in
                        badgeMedal(badge)
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 2)
            }
        }
    }

    private func nextBadge(in items: [RunKit.RunBadge]) -> RunKit.RunBadge? {
        items.first { !$0.earned }
    }

    private func badgeMedal(_ b: RunKit.RunBadge) -> some View {
        let c = Palette.color(b.colorName)
        return VStack(spacing: 6) {
            ZStack {
                if b.earned {
                    HStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(c.opacity(0.55))
                            .frame(width: 8, height: 18)
                            .rotationEffect(.degrees(14))
                        RoundedRectangle(cornerRadius: 2)
                            .fill(c.opacity(0.55))
                            .frame(width: 8, height: 18)
                            .rotationEffect(.degrees(-14))
                    }
                    .offset(y: 20)
                }
                Circle()
                    .fill(b.earned
                          ? AnyShapeStyle(LinearGradient(colors: [c.opacity(0.9), c],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                          : AnyShapeStyle(Palette.subtle))
                    .frame(width: 52, height: 52)
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(b.earned ? 0.55 : 0), lineWidth: 2)
                            .padding(3)
                    }
                    .overlay {
                        if let text = b.text {
                            Text(text)
                                .font(AppFont.round(19))
                                .foregroundStyle(b.earned ? .white : Palette.secondary.opacity(0.55))
                        } else if let symbol = b.symbol {
                            Image(systemName: symbol)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(b.earned ? .white : Palette.secondary.opacity(0.5))
                        }
                    }
                    .overlay(alignment: .bottomTrailing) {
                        if !b.earned {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 7, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 16, height: 16)
                                .background(Palette.secondary.opacity(0.55))
                                .clipShape(Circle())
                                .offset(x: 1, y: 1)
                        }
                    }
                    .shadow(color: b.earned ? c.opacity(0.35) : .clear, radius: 6, x: 0, y: 3)
            }
            .frame(width: 56, height: 62)

            Text(b.title)
                .font(.system(size: 11, weight: b.earned ? .semibold : .regular))
                .foregroundStyle(b.earned ? Palette.text : Palette.secondary)
                .lineLimit(1)
        }
        .frame(width: 64)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(b.title)，\(b.caption)，\(b.earned ? "已点亮" : "未点亮")")
    }

    // MARK: - 成绩列表

    private var recordSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("一起跑过的 10K")
                    .font(AppFont.round(18))
                    .foregroundStyle(Palette.text)
                Text("\(tenK.count) 次")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.color("coral"))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Palette.color("coral").opacity(0.12))
                    .clipShape(Capsule())
                    .monospacedDigit()
                Spacer()
                if let avg = avgPaceSeconds {
                    Text("平均配速 \(RunKit.paceText(Double(avg)))")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.secondary)
                        .monospacedDigit()
                }
            }

            if runs.isEmpty {
                HStack(spacing: 10) {
                    ExpressionView(expression: .sweat, size: 32)
                    Text("小橙还在等你的第一个 10K")
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.secondary)
                    Spacer()
                }
                .softCard(padding: 14)
            } else {
                ForEach(runs, id: \.id) { item in
                    recordRow(item)
                }
            }
        }
    }

    private func recordRow(_ item: RunRecord) -> some View {
        let isPB = item.id == best?.id
        let is10K = RunKit.isTenK(item)
        let accent = isPB ? Palette.color("butter") : Palette.color("coral")
        let delta: Int? = is10K ? deltaByID[item.id] : nil

        return Button {
            Haptics.light()
            editing = item
        } label: {
            HStack(spacing: 12) {
                TextSticker(text: is10K ? "10K" : "\(Int(item.distanceKm))K", tint: accent, size: 38)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(RunKit.clock(item.durationSeconds))
                            .font(AppFont.round(19))
                            .foregroundStyle(Palette.text)
                            .monospacedDigit()
                        if isPB {
                            Text("PB")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Palette.color("coral"))
                                .clipShape(Capsule())
                        }
                    }
                    Text(rowSubtitle(item, is10K: is10K))
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.secondary)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(is10K ? "配速 \(item.paceText)" : String(format: "%.1f km", item.distanceKm))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isPB ? Palette.color("apricot") : Palette.color("coral"))
                        .monospacedDigit()
                    if let delta {
                        if delta > 0 {
                            Text("快 \(RunKit.deltaText(delta))")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Palette.color("moss"))
                                .monospacedDigit()
                        } else if delta < 0 {
                            Text("慢 \(RunKit.deltaText(delta))")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Palette.secondary)
                                .monospacedDigit()
                        } else {
                            Text("与上次持平")
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.secondary)
                        }
                    }
                }
            }
            .softCard(padding: 14)
        }
        .buttonStyle(.plain)
    }

    private func rowSubtitle(_ item: RunRecord, is10K: Bool) -> String {
        var parts = [DateKit.cnDate(item.date)]
        if !is10K { parts.append("非 10K 里程，不计入 PB") }
        if !item.note.isEmpty { parts.append(item.note) }
        return parts.joined(separator: " · ")
    }

    // MARK: - 破 PB 庆祝

    private func celebrationOverlay(_ c: PBRun) -> some View {
        let goalHit = c.goalReached
        let first = c.previousBest == nil
        let lead = goalHit ? "目标" : (first ? "第一个" : "新的")
        let accent = goalHit ? "达成！" : (first ? " 10K！" : " PB！")
        let detail: String = {
            if goalHit, let prev = c.previousBest {
                return "小橙都替你记着：跑进 \(RunKit.clock(goalSeconds))，比之前快了 \(RunKit.deltaText(prev - c.record.durationSeconds))"
            }
            if goalHit { return "第一跑就跑进 \(RunKit.clock(goalSeconds))，小橙开心坏了" }
            if let prev = c.previousBest { return "比上一个 PB 快了 \(RunKit.deltaText(prev - c.record.durationSeconds))" }
            return "从今天起，和小橙一起当 10K 跑者"
        }()

        return ZStack {
            Color(hex: 0x2E2A26).opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture { dismissCelebration() }

            VStack(spacing: 0) {
                Image("deco_confetti")
                    .resizable()
                    .scaledToFill()
                    .frame(height: 116)
                    .frame(maxWidth: .infinity)
                    .clipped()

                VStack(spacing: 10) {
                    ExpressionView(expression: goalHit ? .joytears : .star, size: 64)
                        .frame(width: 78, height: 78)
                        .background(Palette.color("butter").opacity(0.16))
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    (Text(lead).foregroundStyle(Palette.text) + Text(accent).foregroundStyle(Palette.color("coral")))
                        .font(AppFont.playful(26))

                    Text(RunKit.clock(c.record.durationSeconds))
                        .font(AppFont.round(48))
                        .foregroundStyle(Palette.text)
                        .monospacedDigit()

                    Text("配速 \(c.record.paceText) · 10.0 km")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.secondary)

                    Text(detail)
                        .font(.system(size: 13))
                        .foregroundStyle(Palette.secondary)
                        .multilineTextAlignment(.center)

                    Button {
                        dismissCelebration()
                    } label: {
                        Text("收下这份开心")
                            .font(AppFont.round(16))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Palette.hero)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
                .padding(.horizontal, 22)
                .padding(.top, 18)
                .padding(.bottom, 20)
            }
            .frame(maxWidth: 318)
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Palette.line.opacity(0.7), lineWidth: 0.6)
            }
            .shadow(color: Color(hex: 0x2E2A26, alpha: 0.24), radius: 26, x: 0, y: 12)
            .padding(.horizontal, 26)
            .scaleEffect(1)
        }
        .transition(.opacity)
    }
}

// MARK: - 记录 / 编辑成绩

private struct RunEditSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let record: RunRecord?
    let bestSeconds: Int?
    let goalSeconds: Int
    let onSaved: (RunRecord, Bool) -> Void

    @State private var date = Date()
    @State private var hours = 1
    @State private var minutes = 3
    @State private var seconds = 20
    @State private var note = ""
    @State private var isSaving = false

    init(record: RunRecord?, bestSeconds: Int?, goalSeconds: Int,
         onSaved: @escaping (RunRecord, Bool) -> Void) {
        self.record = record
        self.bestSeconds = bestSeconds
        self.goalSeconds = goalSeconds
        self.onSaved = onSaved
        let base = record?.durationSeconds ?? 3800
        _date = State(initialValue: record?.date ?? Date())
        _hours = State(initialValue: min(2, base / 3600))
        _minutes = State(initialValue: (base % 3600) / 60)
        _seconds = State(initialValue: base % 60)
        _note = State(initialValue: record?.note ?? "")
    }

    private var total: Int { hours * 3600 + minutes * 60 + seconds }

    private var liveHint: (text: String, color: Color, symbol: String) {
        if total <= goalSeconds {
            return ("跑进目标 \(RunKit.clock(goalSeconds))！", Color(hex: 0xC0834A), "flag.checkered")
        }
        if let best = bestSeconds {
            if total < best {
                return ("比 PB 快 \(RunKit.deltaText(best - total))", Palette.color("moss"), "arrow.up.right")
            }
            if total == best {
                return ("和 PB 持平", Palette.secondary, "equal")
            }
            return ("距 PB 还差 \(RunKit.deltaText(total - best))", Palette.secondary, "target")
        }
        return ("和小橙跑第一个 10K", Palette.color("coral"), "sparkles")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 8) {
                        Text(RunKit.clock(total))
                            .font(AppFont.round(46))
                            .foregroundStyle(Palette.text)
                            .monospacedDigit()
                        HStack(spacing: 6) {
                            Text("10.0 km")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.color("coral"))
                            Text("·")
                                .foregroundStyle(Palette.secondary)
                            Text("配速 \(RunKit.paceText(Double(total) / 10.0))")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.secondary)
                                .monospacedDigit()
                        }
                        let hint = liveHint
                        HStack(spacing: 4) {
                            Image(systemName: hint.symbol).font(.system(size: 10, weight: .semibold))
                            Text(hint.text).font(.system(size: 12, weight: .semibold)).monospacedDigit()
                        }
                        .foregroundStyle(hint.color)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(hint.color.opacity(0.12))
                        .clipShape(Capsule())
                        .padding(.top, 2)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .listRowBackground(Color.clear)
                }

                Section("成绩") {
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                    HStack {
                        Picker("时", selection: $hours) { ForEach(0...2, id: \.self) { Text("\($0)h") } }
                        Picker("分", selection: $minutes) { ForEach(0...59, id: \.self) { Text("\($0)m") } }
                        Picker("秒", selection: $seconds) { ForEach(0...59, id: \.self) { Text("\($0)s") } }
                    }
                    HStack {
                        Text("距离")
                        Spacer()
                        Text(distanceLabel)
                            .foregroundStyle(Palette.secondary)
                    }
                    TextField("备注（可选）", text: $note)
                        .submitLabel(.done)
                        .onSubmit { Keyboard.dismiss() }
                }

                if record != nil {
                    Section {
                        Button(role: .destructive) {
                            if let r = record { context.delete(r); try? context.save() }
                            dismiss()
                        } label: { Label("删除这条成绩", systemImage: "trash") }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(record == nil ? "记一次 10K" : "改这次成绩")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(isSaving)
            .toolbar {
                KeyboardDoneToolbar()
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .disabled(isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { save() } label: {
                        if isSaving {
                            HStack(spacing: 6) {
                                ProgressView()
                                Text("保存中")
                            }
                        } else {
                            Text("保存")
                        }
                    }
                }
            }
        }
    }

    private var distanceLabel: String {
        if let record, !RunKit.isTenK(record) {
            return String(format: "%.1f km（保留原里程）", record.distanceKm)
        }
        return "10.0 km · 固定"
    }

    private func save() {
        guard !isSaving else { return }
        Keyboard.dismiss()
        isSaving = true
        let old = record?.durationSeconds
        let isPB = total < (bestSeconds ?? Int.max) && (old == nil || total < (old ?? Int.max))
        Task {
            // 短暂停留，让「保存」按钮的转圈与键盘收起动画走完
            try? await Task.sleep(nanoseconds: 450_000_000)
            let saved: RunRecord
            if let r = record {
                r.date = date
                r.durationSeconds = total
                if RunKit.isTenK(r) { r.distanceKm = 10.0 }
                r.note = note
                saved = r
            } else {
                let new = RunRecord(date: date, durationSeconds: total, distanceKm: 10.0, note: note)
                context.insert(new)
                saved = new
            }
            try? context.save()
            onSaved(saved, isPB)
            Haptics.success()
            dismiss()
        }
    }
}

// MARK: - 目标设置

private struct RunGoalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(RunKit.goalKey) private var storedGoal = RunKit.defaultGoal
    let bestSeconds: Int?

    @State private var minutes: Int
    @State private var seconds: Int

    init(current: Int, bestSeconds: Int?) {
        self.bestSeconds = bestSeconds
        let clamped = min(max(current, RunKit.goalRange.lowerBound), RunKit.goalRange.upperBound)
        _minutes = State(initialValue: clamped / 60)
        _seconds = State(initialValue: (clamped % 60) / 5 * 5)
    }

    private var total: Int {
        min(max(minutes * 60 + seconds, RunKit.goalRange.lowerBound), RunKit.goalRange.upperBound)
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    previewCard

                    VStack(alignment: .leading, spacing: 10) {
                        Text("常见目标")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.secondary)
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(RunKit.presets, id: \.self) { p in
                                presetChip(p)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("自定义")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.secondary)
                        VStack(spacing: 0) {
                            Stepper(value: $minutes, in: 35...90) {
                                HStack {
                                    Text("分钟")
                                        .font(.system(size: 14))
                                        .foregroundStyle(Palette.text)
                                    Spacer()
                                    Text("\(minutes)")
                                        .font(AppFont.round(18))
                                        .foregroundStyle(Palette.text)
                                        .monospacedDigit()
                                }
                            }
                            .padding(.vertical, 8)
                            Divider()
                            Stepper(value: $seconds, in: 0...55, step: 5) {
                                HStack {
                                    Text("秒")
                                        .font(.system(size: 14))
                                        .foregroundStyle(Palette.text)
                                    Spacer()
                                    Text(String(format: "%02d", seconds))
                                        .font(AppFont.round(18))
                                        .foregroundStyle(Palette.text)
                                        .monospacedDigit()
                                }
                            }
                            .padding(.vertical, 8)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                        .softCard(padding: 0)
                        .tint(Palette.color("coral"))
                    }

                    Button {
                        storedGoal = total
                        Haptics.success()
                        dismiss()
                    } label: {
                        Text("就定这个啦")
                            .font(AppFont.round(17))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Palette.hero)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Text("目标只用来算进度和配速方案，不会改动你的成绩。")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.secondary)
                        .frame(maxWidth: .infinity)
                }
                .padding(20)
            }
            .background(Palette.background.ignoresSafeArea())
            .navigationTitle("给小橙定个目标")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }

    private var previewCard: some View {
        let tag = RunKit.goalTag(total)
        return VStack(spacing: 8) {
            Text("想跑进多少？")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.heroText.opacity(0.68))
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(RunKit.clock(total))
                    .font(AppFont.round(54))
                    .foregroundStyle(Palette.heroText)
                    .monospacedDigit()
                if let tag {
                    Text(tag)
                        .font(AppFont.round(13))
                        .foregroundStyle(Palette.color("butter"))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Palette.color("butter").opacity(0.18))
                        .clipShape(Capsule())
                }
            }
            Text("目标配速 \(RunKit.paceText(Double(total) / 10.0)) /km")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.color("apricot"))
                .monospacedDigit()
            Text(compareText)
                .font(.system(size: 12))
                .foregroundStyle(Palette.heroText.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .padding(.horizontal, 16)
        .background {
            ZStack(alignment: .topTrailing) {
                LinearGradient(colors: [Color(hex: 0x3B322B), Color(hex: 0x4A342A)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle()
                    .fill(Palette.color("coral").opacity(0.22))
                    .frame(width: 150, height: 150)
                    .blur(radius: 46)
                    .offset(x: 50, y: -60)
                Text("10K")
                    .font(AppFont.round(72))
                    .foregroundStyle(Color.white.opacity(0.06))
                    .offset(x: 12, y: -2)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
        }
    }

    private var compareText: String {
        guard let best = bestSeconds else { return "记下第一次成绩，小橙再帮你比一比" }
        if best <= total {
            return "PB \(RunKit.clock(best)) 已经跑进这个目标啦，可以再大胆一点"
        }
        return "距这个目标还差 \(RunKit.deltaText(best - total))"
    }

    private func presetChip(_ p: Int) -> some View {
        let selected = p == total
        return Button {
            Haptics.light()
            minutes = p / 60
            seconds = p % 60
        } label: {
            VStack(spacing: 2) {
                Text(RunKit.clock(p))
                    .font(AppFont.round(17))
                    .foregroundStyle(selected ? .white : Palette.text)
                    .monospacedDigit()
                Text(RunKit.goalTag(p) ?? "目标")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(selected ? Color.white.opacity(0.85) : Palette.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(selected
                        ? AnyShapeStyle(LinearGradient(colors: [Palette.color("coral"), Palette.color("apricot")],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(Palette.surface))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(selected ? Color.clear : Palette.line.opacity(0.8), lineWidth: 0.6)
            }
        }
        .buttonStyle(.plain)
    }
}
