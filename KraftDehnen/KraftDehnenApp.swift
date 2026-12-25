import SwiftUI
import SwiftData

@main
struct KraftDehnenApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [SetRecord.self, SessionRecord.self])
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Heute", systemImage: "sun.max.fill") }
            TrainingView()
                .tabItem { Label("Training", systemImage: "figure.strengthtraining.traditional") }
            LibraryView()
                .tabItem { Label("Übungen", systemImage: "list.bullet.rectangle") }
            ProgressTabView()
                .tabItem { Label("Fortschritt", systemImage: "chart.line.uptrend.xyaxis") }
        }
    }
}
