import SwiftUI
import SwiftData

@main
struct KraftDehnenApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: WorkoutSession.self, ExerciseLog.self, ExerciseTarget.self)
        } catch {
            fatalError("Datenbank konnte nicht geöffnet werden: \(error)")
        }
        PhoneConnectivity.shared.configure(container: container)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { TodayView() }
                .tabItem { Label("Heute", systemImage: "sun.max.fill") }

            NavigationStack { TrainingView() }
                .tabItem { Label("Training", systemImage: "figure.strengthtraining.traditional") }

            ExerciseListView()
                .tabItem { Label("Übungen", systemImage: "list.bullet") }

            NavigationStack { FortschrittView() }
                .tabItem { Label("Fortschritt", systemImage: "chart.line.uptrend.xyaxis") }
        }
    }
}
