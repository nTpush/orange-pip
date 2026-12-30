import SwiftUI
import SwiftData

@main
struct AndTimeApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.locale, Locale(identifier: "zh_CN"))
                .modelContainer(for: [
                    TimeEvent.self, TimeCapsule.self, Plan.self, PlanDay.self,
                    DayTask.self, DecisionPreset.self, DecisionRecord.self,
                    RunRecord.self, AppMeta.self
                ])
        }
    }
}
