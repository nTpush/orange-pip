import Foundation
import SwiftData

private struct EventDTO: Codable {
    let id: UUID; let title: String; let date: Date; let icon: String
    let colorName: String; let isPinned: Bool; let remindOn: Bool
    let syncToCalendar: Bool?; let createdAt: Date
}
private struct CapsuleDTO: Codable {
    let id: UUID; let title: String; let body: String; let unlockDate: Date
    let createdAt: Date; let openedAt: Date?
}
private struct PlanDTO: Codable {
    let id: UUID; let title: String; let startDate: Date; let endDate: Date; let createdAt: Date
}
private struct PlanDayDTO: Codable {
    let id: UUID; let planID: UUID; let date: Date; let isAllDone: Bool; let sealedAt: Date?
}
private struct TaskDTO: Codable {
    let id: UUID; let dayID: UUID; let name: String; let timeText: String
    let icon: String; let isChecked: Bool; let checkDate: Date?
}
private struct PresetDTO: Codable {
    let id: UUID; let title: String; let optionsText: String
}
private struct DecisionDTO: Codable {
    let id: UUID; let title: String; let result: String; let date: Date
}
private struct RunDTO: Codable {
    let id: UUID; let date: Date; let durationSeconds: Int; let distanceKm: Double; let note: String
}
private struct MetaDTO: Codable {
    let firstLaunchDate: Date; let lastBackupDate: Date?
    let hasSeenOnboarding: Bool?; let sampleHandled: Bool?
}

private struct Snapshot: Codable {
    let version: Int
    let exportedAt: Date
    let events: [EventDTO]
    let capsules: [CapsuleDTO]
    let plans: [PlanDTO]
    let days: [PlanDayDTO]
    let tasks: [TaskDTO]
    let presets: [PresetDTO]
    let decisions: [DecisionDTO]
    let runs: [RunDTO]
    let meta: [MetaDTO]
}

enum BackupManager {
    static let fileName = "小橙搭子-备份.json"

    static func exportData(_ context: ModelContext) throws -> Data {
        let snap = Snapshot(
            version: 1,
            exportedAt: Date(),
            events: (try? context.fetch(FetchDescriptor<TimeEvent>()))?.map {
                EventDTO(id: $0.id, title: $0.title, date: $0.date, icon: $0.icon,
                         colorName: $0.colorName, isPinned: $0.isPinned,
                         remindOn: $0.remindOn, syncToCalendar: $0.syncToCalendar,
                         createdAt: $0.createdAt)
            } ?? [],
            capsules: (try? context.fetch(FetchDescriptor<TimeCapsule>()))?.map {
                CapsuleDTO(id: $0.id, title: $0.title, body: $0.body,
                           unlockDate: $0.unlockDate, createdAt: $0.createdAt, openedAt: $0.openedAt)
            } ?? [],
            plans: (try? context.fetch(FetchDescriptor<Plan>()))?.map {
                PlanDTO(id: $0.id, title: $0.title, startDate: $0.startDate,
                        endDate: $0.endDate, createdAt: $0.createdAt)
            } ?? [],
            days: (try? context.fetch(FetchDescriptor<PlanDay>()))?.map {
                PlanDayDTO(id: $0.id, planID: $0.planID, date: $0.date,
                           isAllDone: $0.isAllDone, sealedAt: $0.sealedAt)
            } ?? [],
            tasks: (try? context.fetch(FetchDescriptor<DayTask>()))?.map {
                TaskDTO(id: $0.id, dayID: $0.dayID, name: $0.name, timeText: $0.timeText,
                        icon: $0.icon, isChecked: $0.isChecked, checkDate: $0.checkDate)
            } ?? [],
            presets: (try? context.fetch(FetchDescriptor<DecisionPreset>()))?.map {
                PresetDTO(id: $0.id, title: $0.title, optionsText: $0.optionsText)
            } ?? [],
            decisions: (try? context.fetch(FetchDescriptor<DecisionRecord>()))?.map {
                DecisionDTO(id: $0.id, title: $0.title, result: $0.result, date: $0.date)
            } ?? [],
            runs: (try? context.fetch(FetchDescriptor<RunRecord>()))?.map {
                RunDTO(id: $0.id, date: $0.date, durationSeconds: $0.durationSeconds,
                       distanceKm: $0.distanceKm, note: $0.note)
            } ?? [],
            meta: (try? context.fetch(FetchDescriptor<AppMeta>()))?.map {
                MetaDTO(firstLaunchDate: $0.firstLaunchDate, lastBackupDate: $0.lastBackupDate,
                        hasSeenOnboarding: $0.hasSeenOnboarding, sampleHandled: $0.sampleHandled)
            } ?? []
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(snap)
    }

    static func importData(_ data: Data, into context: ModelContext) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snap = try decoder.decode(Snapshot.self, from: data)
        guard snap.version == 1 else { throw NSError(domain: "Backup", code: 1) }

        try wipe(in: context)

        for d in snap.events {
            let o = TimeEvent(title: d.title, date: d.date, icon: d.icon,
                              colorName: d.colorName, isPinned: d.isPinned,
                              remindOn: d.remindOn, syncToCalendar: d.syncToCalendar ?? false,
                              createdAt: d.createdAt)
            o.id = d.id; context.insert(o)
        }
        for d in snap.capsules {
            let o = TimeCapsule(title: d.title, body: d.body, unlockDate: d.unlockDate,
                                createdAt: d.createdAt, openedAt: d.openedAt)
            o.id = d.id; context.insert(o)
        }
        for d in snap.plans {
            let o = Plan(title: d.title, startDate: d.startDate, endDate: d.endDate, createdAt: d.createdAt)
            o.id = d.id; o.startDate = d.startDate; o.endDate = d.endDate; context.insert(o)
        }
        for d in snap.days {
            let o = PlanDay(planID: d.planID, date: d.date, isAllDone: d.isAllDone, sealedAt: d.sealedAt)
            o.id = d.id; o.date = d.date; context.insert(o)
        }
        for d in snap.tasks {
            let o = DayTask(dayID: d.dayID, name: d.name, timeText: d.timeText,
                            icon: d.icon, isChecked: d.isChecked, checkDate: d.checkDate)
            o.id = d.id; context.insert(o)
        }
        for d in snap.presets {
            let o = DecisionPreset(title: d.title, options: [])
            o.id = d.id; o.optionsText = d.optionsText; context.insert(o)
        }
        for d in snap.decisions {
            let o = DecisionRecord(title: d.title, result: d.result, date: d.date)
            o.id = d.id; context.insert(o)
        }
        for d in snap.runs {
            let o = RunRecord(date: d.date, durationSeconds: d.durationSeconds,
                              distanceKm: d.distanceKm, note: d.note)
            o.id = d.id; context.insert(o)
        }
        for d in snap.meta {
            let o = AppMeta(firstLaunchDate: d.firstLaunchDate, lastBackupDate: d.lastBackupDate,
                            hasSeenOnboarding: d.hasSeenOnboarding ?? true,
                            sampleHandled: d.sampleHandled ?? true)
            context.insert(o)
        }
        if snap.meta.isEmpty { context.insert(AppMeta(hasSeenOnboarding: true, sampleHandled: true)) }
        try context.save()
    }

    static func wipe(in context: ModelContext) throws {
        try deleteAll(of: TimeEvent.self, in: context)
        try deleteAll(of: TimeCapsule.self, in: context)
        try deleteAll(of: Plan.self, in: context)
        try deleteAll(of: PlanDay.self, in: context)
        try deleteAll(of: DayTask.self, in: context)
        try deleteAll(of: DecisionPreset.self, in: context)
        try deleteAll(of: DecisionRecord.self, in: context)
        try deleteAll(of: RunRecord.self, in: context)
        try deleteAll(of: AppMeta.self, in: context)
    }

    private static func deleteAll<T: PersistentModel>(of type: T.Type, in context: ModelContext) throws {
        let items = try context.fetch(FetchDescriptor<T>())
        for item in items { context.delete(item) }
    }
}
