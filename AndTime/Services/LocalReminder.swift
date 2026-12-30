import Foundation
import UserNotifications

enum LocalReminder {
    private static var center: UNUserNotificationCenter { UNUserNotificationCenter.current() }

    static func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    static func identifier(for event: TimeEvent) -> String {
        "andtime.event.\(event.id.uuidString)"
    }

    static func cancel(for event: TimeEvent) {
        center.removePendingNotificationRequests(withIdentifiers: [identifier(for: event)])
    }

    static func schedule(for event: TimeEvent) async {
        cancel(for: event)
        guard event.remindOn else { return }
        if await authorizationStatus() != .authorized {
            _ = await requestAuthorization()
        }
        guard await authorizationStatus() == .authorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "小橙搭子"
        content.body = "小橙提醒你：今天是「\(event.title)」"
        content.sound = .default

        var comps = Calendar.current.dateComponents([.year, .month, .day], from: event.date)
        comps.hour = 9
        comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: identifier(for: event),
                                            content: content, trigger: trigger)
        try? await center.add(request)
    }

    static func syncAll(_ events: [TimeEvent]) async {
        center.removeAllPendingNotificationRequests()
        for event in events where event.remindOn {
            await schedule(for: event)
        }
    }
}
