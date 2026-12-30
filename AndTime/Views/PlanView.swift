import SwiftUI
import SwiftData

struct PlanView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Plan.startDate) private var plans: [Plan]
    @Query private var days: [PlanDay]
    @Query private var tasks: [DayTask]

    @State private var selectedPlanID: UUID?
    @State private var showNewPlan = false
    @State private var showAddTask = false
    @State private var cursorDate = DateKit.dayStart(Date())
    @State private var showStamp = false

    private var currentPlan: Plan? {
        plans.first { $0.id == selectedPlanID } ?? plans.first
    }

    private var currentDay: PlanDay? {
        guard let plan = currentPlan else { return nil }
        return days.first { $0.planID == plan.id && DateKit.key($0.date) == DateKit.key(cursorDate) }
    }

    private var currentTasks: [DayTask] {
        guard let day = currentDay else { return [] }
        return tasks.filter { $0.dayID == day.id }
    }

    private var completedCount: Int {
        guard let plan = currentPlan else { return 0 }
        return days.filter { $0.planID == plan.id && $0.isAllDone }.count
    }

    private var persistedDays: Int {
        guard let plan = currentPlan else { return 0 }
        let end = min(DateKit.dayStart(Date()), plan.endDate)
        return max(0, DateKit.daysBetween(plan.startDate, end) + 1)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                if plans.isEmpty {
                    emptyPlan
                } else {
                    planSwitcher
                    dayCard
                    if let day = currentDay, !currentTasks.isEmpty {
                        taskList(day: day)
                    } else {
                        HStack(spacing: 10) {
                            ExpressionView(expression: .blank, size: 30)
                            Text("今天可以什么都不安排")
                                .font(.system(size: 13))
                                .foregroundStyle(Palette.secondary)
                            Spacer()
                        }
                        .softCard(padding: 15)
                    }
                    statsBar
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle("安排")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 10) {
                    if currentPlan != nil {
                        Button { Haptics.light(); SampleGate.shared.request(in: context) { showAddTask = true } } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 32, height: 32)
                                .background(Palette.color("moss"))
                                .clipShape(Circle())
                        }
                    }
                    Button { Haptics.light(); SampleGate.shared.request(in: context) { showNewPlan = true } } label: {
                        Image(systemName: "square.stack.3d.up")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Palette.secondary)
                            .frame(width: 32, height: 32)
                            .background(Palette.surface)
                            .clipShape(Circle())
                    }
                }
            }
        }
        .sheet(isPresented: $showNewPlan) { NewPlanView() }
        .sheet(isPresented: $showAddTask) { AddTaskView(day: currentDay) }
        .onChange(of: currentPlan?.id) { _, newID in
            if let plan = plans.first(where: { $0.id == newID }) {
                let upper = min(DateKit.dayStart(Date()), plan.endDate)
                cursorDate = max(plan.startDate, min(cursorDate, upper))
            }
        }
        .task {
            if let plan = currentPlan {
                let upper = min(DateKit.dayStart(Date()), plan.endDate)
                cursorDate = max(plan.startDate, min(cursorDate, upper))
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Text(currentPlan?.title ?? "和小橙一起安排")
                    .font(AppFont.round(25))
                    .foregroundStyle(Palette.text)
                ExpressionView(expression: .dull, size: 32)
                AccentDots()
            }
            if let plan = currentPlan {
                Text("\(DateKit.shortDate(plan.startDate)) — \(DateKit.shortDate(plan.endDate)) · 共 \(plan.totalDays) 天")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.secondary)
            }
        }
        .padding(.top, 6)
    }

    private var emptyPlan: some View {
        VStack(spacing: 14) {
            ExpressionView(expression: .dull, size: 72)
            Text("还没有要一起做的事")
                .font(AppFont.round(19))
                .foregroundStyle(Palette.text)
            Button("开始一项安排") { SampleGate.shared.request(in: context) { showNewPlan = true } }
                .font(AppFont.round(15))
                .foregroundStyle(.white)
                .padding(.horizontal, 22).padding(.vertical, 10)
                .background(Palette.color("moss"))
                .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity)
        .softCard(padding: 28)
        .stickerTape(Palette.color("moss"))
    }

    private var planSwitcher: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(plans, id: \.id) { plan in
                    Button {
                        selectedPlanID = plan.id
                        Haptics.light()
                    } label: {
                        Text(plan.title)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(currentPlan?.id == plan.id ? .white : Palette.secondary)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(currentPlan?.id == plan.id ? Palette.color("moss") : Palette.surface)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var dayCard: some View {
        let isToday = DateKit.key(cursorDate) == DateKit.key(Date())
        let sealed = currentDay?.isAllDone == true
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("周\(DateKit.weekday(cursorDate))\(isToday ? " · 今天" : "")")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.color("moss"))
                    Text(DateKit.cnDate(cursorDate))
                        .font(AppFont.round(26))
                        .foregroundStyle(Palette.text)
                }
                Spacer()
                if let term = DateKit.solarTerm(cursorDate) {
                    Text(term)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.color("apricot"))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Palette.color("apricot").opacity(0.14))
                        .clipShape(Capsule())
                }
            }
            HStack {
                Button { moveDay(-1) } label: {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(canGoPrevious ? Palette.color("moss") : Palette.line)
                }
                .disabled(!canGoPrevious)
                Spacer()
                if sealed {
                    HStack(spacing: 6) {
                        ExpressionView(expression: .star, size: 26)
                        (
                            Text("盖章啦").foregroundStyle(Palette.color("coral"))
                            + Text("～").foregroundStyle(Palette.complement)
                        )
                        .font(AppFont.playful(16))
                    }
                    .scaleEffect(showStamp ? 1.12 : 1)
                    .animation(.spring(response: 0.3, dampingFraction: 0.5), value: showStamp)
                } else {
                    Text(isToday ? "都勾完，小橙就给你盖章" : "这一天还没盖到章")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.secondary)
                }
                Spacer()
                Button { moveDay(1) } label: {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(canGoNext ? Palette.color("moss") : Palette.line)
                }
                .disabled(!canGoNext)
            }
        }
        .softCard(padding: 18)
        .stickerTape(Palette.color("moss"))
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    if value.translation.width < -40 { moveDay(-1) }
                    else if value.translation.width > 40 { moveDay(1) }
                }
        )
    }

    private var canGoPrevious: Bool {
        guard let plan = currentPlan else { return false }
        return DateKit.key(cursorDate) > DateKit.key(plan.startDate)
    }

    private var canGoNext: Bool {
        guard let plan = currentPlan else { return false }
        return DateKit.key(cursorDate) < DateKit.key(min(DateKit.dayStart(Date()), plan.endDate))
    }

    private func moveDay(_ delta: Int) {
        guard let plan = currentPlan else { return }
        let lower = plan.startDate
        let upper = min(DateKit.dayStart(Date()), plan.endDate)
        let next = DateKit.addDays(delta, to: cursorDate)
        guard next >= lower && next <= upper else { return }
        cursorDate = next
        Haptics.light()
    }

    private func taskList(day: PlanDay) -> some View {
        VStack(spacing: 10) {
            ForEach(currentTasks, id: \.id) { item in
                Button {
                    toggle(item, in: day)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22))
                            .foregroundStyle(item.isChecked ? Palette.color("moss") : Palette.line)
                        if !item.timeText.isEmpty {
                            Text(item.timeText)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.secondary)
                                .monospacedDigit()
                        }
                        Image(systemName: item.icon)
                            .font(.system(size: 14))
                            .foregroundStyle(Palette.color(iconColor(for: item.icon)))
                        Text(item.name)
                            .font(.system(size: 15))
                            .foregroundStyle(item.isChecked ? Palette.secondary : Palette.text)
                            .strikethrough(item.isChecked, color: Palette.secondary)
                        Spacer()
                    }
                    .softCard(padding: 14)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func iconColor(for symbol: String) -> String {
        iconCatalog.first { $0.0 == symbol }?.1 ?? "ink"
    }

    private func toggle(_ item: DayTask, in day: PlanDay) {
        item.isChecked.toggle()
        item.checkDate = item.isChecked ? Date() : nil
        let all = currentTasks
        let finished = !all.isEmpty && all.allSatisfy { $0.isChecked }
        if finished {
            day.isAllDone = true
            day.sealedAt = Date()
            Haptics.success()
            withAnimation { showStamp = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                withAnimation { showStamp = false }
            }
        } else {
            day.isAllDone = false
            day.sealedAt = nil
            Haptics.light()
        }
        try? context.save()
    }

    private var statsBar: some View {
        HStack(spacing: 12) {
            statCell(value: "\(persistedDays)", label: "一起坚持")
            statCell(value: "\(completedCount)", label: "盖过章的日子")
        }
    }

    private func statCell(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(AppFont.round(29))
                .foregroundStyle(Palette.color("moss"))
                .monospacedDigit()
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Palette.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard(padding: 16)
    }
}

private struct NewPlanView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var startDate = DateKit.dayStart(Date())
    @State private var endDate = DateKit.addDays(13)
    @State private var isCreating = false

    var body: some View {
        NavigationStack {
            Form {
                Section("计划") {
                    TextField("给这个计划起个名字", text: $title)
                        .submitLabel(.done)
                        .onSubmit { Keyboard.dismiss() }
                    DatePicker("开始日期", selection: $startDate, displayedComponents: .date)
                    DatePicker("结束日期", selection: $endDate, displayedComponents: .date)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("新建安排")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(isCreating)
            .toolbar {
                KeyboardDoneToolbar()
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .disabled(isCreating)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { create() } label: {
                        if isCreating {
                            HStack(spacing: 6) {
                                ProgressView()
                                Text("创建中")
                            }
                        } else {
                            Text("创建")
                        }
                    }
                }
            }
        }
    }

    private func create() {
        Keyboard.dismiss()
        isCreating = true
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            let start = min(startDate, endDate)
            let end = max(startDate, endDate)
            let plan = Plan(title: clean.isEmpty ? "我的安排" : clean,
                            startDate: start, endDate: end)
            context.insert(plan)
            let count = DateKit.daysBetween(start, end)
            for i in 0...count {
                context.insert(PlanDay(planID: plan.id, date: DateKit.addDays(i, to: start)))
            }
            try? context.save()
            Haptics.success()
            dismiss()
        }
    }
}

private struct AddTaskView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let day: PlanDay?
    @State private var name = ""
    @State private var hasTime = false
    @State private var hour = 8
    @State private var minute = 0
    @State private var icon = "checkmark.circle"
    @State private var isAdding = false
    @State private var toastMessage = ""

    private var timeText: String {
        hasTime ? String(format: "%02d:%02d", hour, minute) : ""
    }

    private let taskIcons: [(String, String)] =
        [("checkmark.circle", "moss"), ("figure.walk", "teal")] + Array(iconCatalog.prefix(18))

    var body: some View {
        NavigationStack {
            Form {
                Section("当天安排") {
                    TextField("想一起做点什么", text: $name)
                        .submitLabel(.done)
                        .onSubmit { Keyboard.dismiss() }
                    Toggle("设置时间", isOn: $hasTime)
                    if hasTime {
                        HStack(spacing: 8) {
                            Picker("小时", selection: $hour) {
                                ForEach(0..<24, id: \.self) { Text(String(format: "%02d", $0)).tag($0) }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                            .frame(width: 84, height: 108)
                            .clipped()

                            Text(":")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(Palette.secondary)

                            Picker("分钟", selection: $minute) {
                                ForEach(0..<60, id: \.self) { Text(String(format: "%02d", $0)).tag($0) }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                            .frame(width: 84, height: 108)
                            .clipped()

                            Spacer()
                            Text(timeText)
                                .font(.system(size: 20, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(Palette.text)
                        }
                        .padding(.vertical, 4)
                    }
                }
                Section("图标") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 10) {
                        ForEach(taskIcons, id: \.0) { sym, colorName in
                            Button {
                                icon = sym
                                Haptics.light()
                            } label: {
                                Image(systemName: sym)
                                    .font(.system(size: 17))
                                    .frame(width: 42, height: 42)
                                    .foregroundStyle(icon == sym ? .white : Palette.color(colorName))
                                    .background(icon == sym ? Palette.color(colorName) : Palette.color(colorName).opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("添加安排")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(isAdding)
            .toolbar {
                KeyboardDoneToolbar()
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .disabled(isAdding)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { add() } label: {
                        if isAdding {
                            HStack(spacing: 6) {
                                ProgressView()
                                Text("添加中")
                            }
                        } else {
                            Text("添加")
                        }
                    }
                }
            }
            .toast(toastMessage)
        }
    }

    private func add() {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let day else { return }
        guard !clean.isEmpty else { return remind("先写点想做的事吧") }
        Keyboard.dismiss()
        isAdding = true
        Task {
            try? await Task.sleep(nanoseconds: 450_000_000)
            context.insert(DayTask(dayID: day.id, name: clean, timeText: timeText, icon: icon))
            try? context.save()
            Haptics.success()
            dismiss()
        }
    }

    private func remind(_ message: String) {
        Haptics.warning()
        toastMessage = message
        Task {
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            if toastMessage == message { toastMessage = "" }
        }
    }
}
