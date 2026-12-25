import SwiftUI
import SwiftData

/// Übungsliste eines Plans.
struct PlanRows: View {
    let items: [PlanItem]

    var body: some View {
        ForEach(items) { item in
            NavigationLink {
                ExerciseDetailView(exercise: item.exercise)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: item.exercise.category.symbol)
                        .foregroundStyle(item.exercise.category.color)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.exercise.name)
                        Text("\(item.exercise.category.rawValue) · \(item.summary)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

struct StartButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Training starten", systemImage: "play.fill")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .listRowBackground(Color.clear)
    }
}

/// Button zum manuellen Senden des Plans an die Apple Watch (nur sichtbar, wenn die Watch-App installiert ist).
struct WatchSendRow: View {
    let items: [PlanItem]
    let focus: String
    let targets: [String: Int]

    @ObservedObject private var connectivity = PhoneConnectivity.shared
    @State private var sent = false

    var body: some View {
        if connectivity.watchInstalled {
            Button {
                sent = connectivity.sendPlan(items, focus: focus, targets: targets)
                Task {
                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                    sent = false
                }
            } label: {
                Label(sent ? "An Watch gesendet" : "An Apple Watch senden",
                      systemImage: sent ? "checkmark" : "applewatch")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .listRowBackground(Color.clear)
        }
    }
}

struct TodayView: View {
    @Query private var targetRows: [ExerciseTarget]
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]

    @State private var shuffle = 0
    @State private var showPlayer = false
    @State private var showSettings = false

    private let focus = TrainingFocus.forToday()
    private let minutes = 30

    private var targets: [String: Int] {
        Dictionary(uniqueKeysWithValues: targetRows.map { ($0.exerciseID, $0.target) })
    }

    private var plan: [PlanItem] {
        Planner.plan(focus: focus, minutes: minutes, targets: targets,
                     seed: Planner.seed(shuffle: shuffle))
    }

    var body: some View {
        let items = plan
        let totalMinutes = max(1, items.reduce(0) { $0 + $1.estimatedSeconds } / 60)

        List {
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Heute: \(focus.rawValue)")
                            .font(.title2.bold())
                        Text("ca. \(totalMinutes) Minuten · \(items.count) Übungen")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Label("\(Stats.streak(sessions))", systemImage: "flame.fill")
                        .foregroundStyle(.orange)
                        .font(.headline)
                }
            }

            Section {
                StartButton { showPlayer = true }
                Button {
                    shuffle += 1
                } label: {
                    Label("Andere Übungen", systemImage: "shuffle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .listRowBackground(Color.clear)
                WatchSendRow(items: items, focus: focus.rawValue, targets: targets)
            }

            Section("Übungen") {
                PlanRows(items: items)
            }
        }
        .navigationTitle("Heute")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .fullScreenCover(isPresented: $showPlayer) {
            PlayerView(items: items, focusName: focus.rawValue)
        }
        .onAppear { pushToWatch() }
        .onChange(of: shuffle) { _, _ in pushToWatch() }
    }

    private func pushToWatch() {
        PhoneConnectivity.shared.sendPlan(plan, focus: focus.rawValue, targets: targets)
    }
}

struct TrainingView: View {
    @Query private var targetRows: [ExerciseTarget]

    @State private var focus: TrainingFocus = .ganzkoerper
    @State private var minutes = 30
    @State private var shuffle = 0
    @State private var showPlayer = false
    @State private var showSettings = false

    private var targets: [String: Int] {
        Dictionary(uniqueKeysWithValues: targetRows.map { ($0.exerciseID, $0.target) })
    }

    var body: some View {
        let items = Planner.plan(focus: focus, minutes: minutes, targets: targets,
                                 seed: Planner.seed(shuffle: shuffle + 100))
        let totalMinutes = max(1, items.reduce(0) { $0 + $1.estimatedSeconds } / 60)

        List {
            Section("Auswahl") {
                Picker("Schwerpunkt", selection: $focus) {
                    ForEach(TrainingFocus.allCases) { f in
                        Text(f.rawValue).tag(f)
                    }
                }
                Picker("Dauer", selection: $minutes) {
                    Text("15 min").tag(15)
                    Text("30 min").tag(30)
                    Text("45 min").tag(45)
                }
                .pickerStyle(.segmented)
            }

            Section {
                StartButton { showPlayer = true }
                    .disabled(items.isEmpty)
                Button {
                    shuffle += 1
                } label: {
                    Label("Andere Übungen", systemImage: "shuffle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .listRowBackground(Color.clear)
                WatchSendRow(items: items, focus: focus.rawValue, targets: targets)
            }

            Section("Vorschau · ca. \(totalMinutes) Minuten") {
                PlanRows(items: items)
            }
        }
        .navigationTitle("Training")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .fullScreenCover(isPresented: $showPlayer) {
            PlayerView(items: items, focusName: focus.rawValue)
        }
    }
}
