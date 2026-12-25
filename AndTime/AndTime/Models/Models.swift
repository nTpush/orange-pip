import Foundation
import SwiftData

@Model
final class TimeEvent {
    var id: UUID
    var title: String
    var date: Date
    var icon: String
    var colorName: String
    var isPinned: Bool
    var remindOn: Bool
    var syncToCalendar: Bool
    var calendarEventID: String?
    var createdAt: Date

    init(title: String, date: Date, icon: String = "heart.fill", colorName: String = "ink",
         isPinned: Bool = false, remindOn: Bool = false, syncToCalendar: Bool = false,
         calendarEventID: String? = nil, createdAt: Date = Date()) {
        self.id = UUID()
        self.title = title
        self.date = date
        self.icon = icon
        self.colorName = colorName
        self.isPinned = isPinned
        self.remindOn = remindOn
        self.syncToCalendar = syncToCalendar
        self.calendarEventID = calendarEventID
        self.createdAt = createdAt
    }

    var dayStart: Date { Calendar.current.startOfDay(for: date) }
    var daysFromToday: Int {
        let today = Calendar.current.startOfDay(for: Date())
        return Calendar.current.dateComponents([.day], from: today, to: dayStart).day ?? 0
    }
}

@Model
final class TimeCapsule {
    var id: UUID
    var title: String
    var body: String
    var unlockDate: Date
    var createdAt: Date
    var openedAt: Date?

    init(title: String, body: String, unlockDate: Date, createdAt: Date = Date(), openedAt: Date? = nil) {
        self.id = UUID()
        self.title = title
        self.body = body
        self.unlockDate = unlockDate
        self.createdAt = createdAt
        self.openedAt = openedAt
    }

    var isUnlocked: Bool { Date() >= unlockDate }
}

@Model
final class Plan {
    var id: UUID
    var title: String
    var startDate: Date
    var endDate: Date
    var createdAt: Date

    init(title: String, startDate: Date, endDate: Date, createdAt: Date = Date()) {
        self.id = UUID()
        self.title = title
        self.startDate = Calendar.current.startOfDay(for: startDate)
        self.endDate = Calendar.current.startOfDay(for: endDate)
        self.createdAt = createdAt
    }

    var totalDays: Int {
        max(1, Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0 + 1)
    }
}

@Model
final class PlanDay {
    var id: UUID
    var planID: UUID
    var date: Date
    var isAllDone: Bool
    var sealedAt: Date?

    init(planID: UUID, date: Date, isAllDone: Bool = false, sealedAt: Date? = nil) {
        self.id = UUID()
        self.planID = planID
        self.date = Calendar.current.startOfDay(for: date)
        self.isAllDone = isAllDone
        self.sealedAt = sealedAt
    }
}

@Model
final class DayTask {
    var id: UUID
    var dayID: UUID
    var name: String
    var timeText: String
    var icon: String
    var isChecked: Bool
    var checkDate: Date?

    init(dayID: UUID, name: String, timeText: String = "", icon: String = "checkmark.circle",
         isChecked: Bool = false, checkDate: Date? = nil) {
        self.id = UUID()
        self.dayID = dayID
        self.name = name
        self.timeText = timeText
        self.icon = icon
        self.isChecked = isChecked
        self.checkDate = checkDate
    }
}

@Model
final class DecisionPreset {
    var id: UUID
    var title: String
    var optionsText: String

    init(title: String, options: [String]) {
        self.id = UUID()
        self.title = title
        self.optionsText = options.joined(separator: "\n")
    }

    var options: [String] {
        optionsText.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}

@Model
final class DecisionRecord {
    var id: UUID
    var title: String
    var result: String
    var date: Date

    init(title: String, result: String, date: Date = Date()) {
        self.id = UUID()
        self.title = title
        self.result = result
        self.date = date
    }
}

@Model
final class RunRecord {
    var id: UUID
    var date: Date
    var durationSeconds: Int
    var distanceKm: Double
    var note: String

    init(date: Date, durationSeconds: Int, distanceKm: Double = 10.0, note: String = "") {
        self.id = UUID()
        self.date = Calendar.current.startOfDay(for: date)
        self.durationSeconds = durationSeconds
        self.distanceKm = distanceKm
        self.note = note
    }

    var paceText: String {
        let secPerKm = Double(durationSeconds) / max(0.1, distanceKm)
        let m = Int(secPerKm) / 60
        let s = Int(secPerKm) % 60
        return String(format: "%d'%02d\"", m, s)
    }

    var durationText: String {
        let h = durationSeconds / 3600
        let m = (durationSeconds % 3600) / 60
        let s = durationSeconds % 60
        return String(format: "%d:%02d:%02d", h, m, s)
    }
}

@Model
final class AppMeta {
    var firstLaunchDate: Date
    var lastBackupDate: Date?
    var hasSeenOnboarding: Bool
    var sampleHandled: Bool

    init(firstLaunchDate: Date = Date(), lastBackupDate: Date? = nil,
         hasSeenOnboarding: Bool = false, sampleHandled: Bool = false) {
        self.firstLaunchDate = firstLaunchDate
        self.lastBackupDate = lastBackupDate
        self.hasSeenOnboarding = hasSeenOnboarding
        self.sampleHandled = sampleHandled
    }
}

enum SeedData {
    static func loadSamples(in context: ModelContext) {
        let metas = (try? context.fetch(FetchDescriptor<AppMeta>())) ?? []
        let seen = metas.first?.hasSeenOnboarding ?? false
        let lastBackup = metas.first?.lastBackupDate
        let handled = metas.first?.sampleHandled ?? false
        for meta in metas { context.delete(meta) }
        seed(in: context, hasSeenOnboarding: seen, lastBackupDate: lastBackup,
             sampleHandled: handled)
    }

    private static func seed(in context: ModelContext,
                             hasSeenOnboarding: Bool = false,
                             lastBackupDate: Date? = nil,
                             sampleHandled: Bool = false) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        func offset(_ days: Int) -> Date {
            cal.date(byAdding: .day, value: days, to: today) ?? today
        }

        context.insert(AppMeta(firstLaunchDate: offset(-128),
                               lastBackupDate: lastBackupDate,
                               hasSeenOnboarding: hasSeenOnboarding,
                               sampleHandled: sampleHandled))

        let events: [(String, Int, String, String, Bool)] = [
            ("年度计划目标", 128, "star.fill", "butter", true),
            ("整理本周待办", 0, "square.and.pencil", "teal", false),
            ("假期出行", 66, "paperplane.fill", "sky", false),
            ("完成一次 10 公里", -418, "figure.run", "moss", false),
            ("阅读计划", 21, "book.fill", "lavender", false)
        ]
        for (title, days, icon, color, pinned) in events {
            context.insert(TimeEvent(title: title, date: offset(days), icon: icon,
                                     colorName: color, isPinned: pinned))
        }

        context.insert(TimeCapsule(title: "写给半年后的自己",
                                   body: "这是一条演示内容。你可以在到期日之后打开查看，也可以随时创建自己的时间胶囊。",
                                   unlockDate: offset(180), createdAt: offset(-30)))
        context.insert(TimeCapsule(title: "已解锁的示例",
                                   body: "示例内容：到期后胶囊会自动解锁，可在此查看当时写下的文字。",
                                   unlockDate: offset(-7), createdAt: offset(-120),
                                   openedAt: offset(-7)))

        let plan = Plan(title: "每日习惯", startDate: offset(-6), endDate: offset(7))
        context.insert(plan)
        let taskNames = [("08:00", "阅读 20 分钟", "book.fill"),
                         ("19:30", "运动与拉伸", "figure.run"),
                         ("22:00", "整理当日记录", "cup.and.saucer.fill")]
        for dayOffset in -6...7 {
            let dayDate = offset(dayOffset)
            let day = PlanDay(planID: plan.id, date: dayDate)
            context.insert(day)
            for (idx, item) in taskNames.enumerated() {
                let checked = dayOffset < 0 && (idx == 0 || (dayOffset > -4 && idx == 1))
                context.insert(DayTask(dayID: day.id, name: item.1, timeText: item.0,
                                       icon: item.2, isChecked: checked,
                                       checkDate: checked ? dayDate : nil))
            }
            if dayOffset < 0 && (idxAllDone(dayOffset)) {
                day.isAllDone = true
                day.sealedAt = dayDate
            }
        }

        let presets: [(String, [String])] = [
            ("午餐吃什么", ["米饭", "面食", "轻食"]),
            ("咖啡喝什么", ["美式", "拿铁", "燕麦拿铁"]),
            ("周末怎么安排", ["看书", "运动", "出门走走"]),
            ("出行方式", ["地铁", "公交", "骑行"]),
            ("今晚做什么", ["自己做饭", "外出用餐", "点外卖"])
        ]
        for (title, options) in presets {
            context.insert(DecisionPreset(title: title, options: options))
        }

        let runs: [(Int, Int)] = [
            (-10, 3794), (-24, 3910), (-38, 4126), (-52, 4559), (-66, 4558)
        ]
        for (dayOffset, sec) in runs {
            context.insert(RunRecord(date: offset(dayOffset), durationSeconds: sec))
        }

        try? context.save()
    }

    private static func idxAllDone(_ dayOffset: Int) -> Bool {
        dayOffset == -1 || dayOffset == -3 || dayOffset == -5
    }
}
