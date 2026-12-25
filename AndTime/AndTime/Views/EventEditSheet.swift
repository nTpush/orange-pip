import SwiftUI
import SwiftData

struct EventEditSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let event: TimeEvent?

    @State private var title: String
    @State private var date: Date
    @State private var icon: String
    @State private var colorName: String
    @State private var isPinned: Bool
    @State private var remindOn: Bool
    @State private var syncToCalendar: Bool
    @State private var statusMessage = ""

    init(event: TimeEvent?) {
        self.event = event
        _title = State(initialValue: event?.title ?? "")
        _date = State(initialValue: event?.date ?? Date())
        _icon = State(initialValue: event?.icon ?? "heart.fill")
        _colorName = State(initialValue: event?.colorName ?? "coral")
        _isPinned = State(initialValue: event?.isPinned ?? false)
        _remindOn = State(initialValue: event?.remindOn ?? false)
        _syncToCalendar = State(initialValue: event?.syncToCalendar ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("事件信息") {
                    TextField("要记下什么日子？", text: $title)
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                    Toggle("放在首页最上面", isOn: $isPinned)
                    Toggle("当天早上 9 点提醒我", isOn: $remindOn)
                    Toggle("同步到系统日历", isOn: $syncToCalendar)
                }
                Section("挑个颜色") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) {
                        ForEach(Palette.order, id: \.self) { name in
                            Button {
                                colorName = name
                                Haptics.light()
                            } label: {
                                Circle()
                                    .fill(Palette.color(name))
                                    .frame(width: 30, height: 30)
                                    .overlay {
                                        if colorName == name {
                                            Image(systemName: "check")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundStyle(.white)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }
                if event != nil {
                    Section {
                        Button(role: .destructive) { delete() } label: {
                            Label("删除事件", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(event == nil ? "记下新日子" : "改这个日子")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { Task { await save() } }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .overlay(alignment: .bottom) {
                if !statusMessage.isEmpty {
                    Text(statusMessage)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(Palette.text.opacity(0.85))
                        .clipShape(Capsule())
                        .padding(.bottom, 24)
                }
            }
        }
    }

    private func save() async {
        let clean = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let wantCalendarSync = syncToCalendar
        let target: TimeEvent
        if let existing = event {
            existing.title = clean
            existing.date = date
            existing.icon = icon
            existing.colorName = colorName
            existing.isPinned = isPinned
            existing.remindOn = remindOn
            existing.syncToCalendar = wantCalendarSync
            target = existing
        } else {
            if isPinned {
                for other in (try? context.fetch(FetchDescriptor<TimeEvent>())) ?? [] where other.isPinned {
                    other.isPinned = false
                }
            }
            target = TimeEvent(title: clean, date: date, icon: icon, colorName: colorName,
                               isPinned: isPinned, remindOn: remindOn,
                               syncToCalendar: wantCalendarSync)
            context.insert(target)
        }
        try? context.save()

        if wantCalendarSync {
            let ok = await CalendarSync.sync(target)
            if !ok {
                syncToCalendar = false
                target.syncToCalendar = false
                try? context.save()
                statusMessage = "日历未授权，本次未同步"
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                statusMessage = ""
            }
        } else {
            await CalendarSync.remove(identifier: target.calendarEventID)
            target.calendarEventID = nil
            try? context.save()
        }

        await LocalReminder.schedule(for: target)
        Haptics.success()
        dismiss()
    }

    private func delete() {
        guard let existing = event else { return }
        let calendarID = existing.calendarEventID
        LocalReminder.cancel(for: existing)
        context.delete(existing)
        try? context.save()
        Task { await CalendarSync.remove(identifier: calendarID) }
        Haptics.medium()
        dismiss()
    }
}
