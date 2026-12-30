import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TimeEvent.date) private var events: [TimeEvent]
    @State private var showOnboarding = false
    @State private var tab = 0

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { TimeView(onOpenRun: { tab = 3 }) }
                .tabItem {
                    Image("tab_time").renderingMode(.original)
                    Text("日子")
                }
                .tag(0)
            NavigationStack { PlanView() }
                .tabItem {
                    Image("tab_plan").renderingMode(.original)
                    Text("安排")
                }
                .tag(1)
            NavigationStack { DecideView() }
                .tabItem {
                    Image("tab_decide").renderingMode(.original)
                    Text("决定")
                }
                .tag(2)
            NavigationStack { RunView() }
                .tabItem {
                    Image("tab_run").renderingMode(.original)
                    Text("奔跑")
                }
                .tag(3)
        }
        .tint(Palette.color("coral"))
        .overlay {
            CompanionOverlay()
        }
        .task {
            var metas = (try? context.fetch(FetchDescriptor<AppMeta>())) ?? []
            if metas.isEmpty {
                SeedData.loadSamples(in: context)
                metas = (try? context.fetch(FetchDescriptor<AppMeta>())) ?? []
            }
            if let first = metas.first {
                if !first.hasSeenOnboarding { showOnboarding = true }
            } else {
                let meta = AppMeta(hasSeenOnboarding: true, sampleHandled: true)
                context.insert(meta)
                try? context.save()
            }
            let allEvents = (try? context.fetch(FetchDescriptor<TimeEvent>())) ?? events
            await LocalReminder.syncAll(allEvents)
        }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView()
        }
    }
}
