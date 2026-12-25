import Foundation
import EventKit

/// 只与系统日历本地数据库交互，不发起任何网络请求。
@MainActor
enum CalendarSync {
    private static let store = EKEventStore()

    static func authorizationStatus() -> EKAuthorizationStatus {
        EKEventStore.authorizationStatus(for: .event)
    }

    static var isAuthorized: Bool {
        authorizationStatus() == .fullAccess
    }

    static func requestAccess() async -> Bool {
        (try? await store.requestFullAccessToEvents()) ?? false
    }

    /// 按事件当前开关，创建/更新或移除系统日历中的对应全天日程。
    @discardableResult
    static func sync(_ event: TimeEvent) async -> Bool {
        guard event.syncToCalendar else {
            await remove(identifier: event.calendarEventID)
            event.calendarEventID = nil
            return true
        }
        guard await requestAccess() else { return false }

        let ekEvent: EKEvent
        if let id = event.calendarEventID, let existing = store.event(withIdentifier: id) {
            ekEvent = existing
        } else {
            ekEvent = EKEvent(eventStore: store)
        }

        let start = Calendar.current.startOfDay(for: event.date)
        ekEvent.title = event.title
        ekEvent.isAllDay = true
        ekEvent.startDate = start
        ekEvent.endDate = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start
        ekEvent.notes = "由本机应用同步"
        ekEvent.calendar = store.defaultCalendarForNewEvents

        do {
            try store.save(ekEvent, span: .thisEvent)
            event.calendarEventID = ekEvent.eventIdentifier
            return true
        } catch {
            return false
        }
    }

    /// 仅凭已保存的标识符移除日程，不触碰 SwiftData 对象，供删除事件时调用。
    static func remove(identifier: String?) async {
        guard let identifier, await requestAccess() else { return }
        guard let existing = store.event(withIdentifier: identifier) else { return }
        try? store.remove(existing, span: .thisEvent)
    }
}
