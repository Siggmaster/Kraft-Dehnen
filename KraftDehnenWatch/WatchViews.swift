import SwiftUI

struct WatchHomeView: View {
    @ObservedObject private var connectivity = WatchConnectivityManager.shared
    @AppStorage("voiceEnabled") private var voiceEnabled = false

    var body: some View {
        NavigationStack {
            List {
                if connectivity.items.isEmpty {
                    Section {
                        Text("Noch kein Plan. Öffnen Sie die App auf dem iPhone oder erstellen Sie hier einen Tagesplan.")
                            .font(.footnote)
                    }
                } else {
                    Section {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(connectivity.focus)
                                .font(.headline)
                            Text("\(connectivity.items.count) Übungen · ca. \(minutes) min")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        NavigationLink {
                            WatchPlayerView(items: connectivity.items, focus: connectivity.focus)
                        } label: {
                            Label("Starten", systemImage: "play.fill")
                                .foregroundStyle(.green)
                        }
                    }

                    Section("Übungen") {
                        ForEach(connectivity.items) { item in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.exercise.name)
                                    .font(.footnote)
                                Text(item.summary)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section {
                    Button {
                        connectivity.useLocalPlan()
                    } label: {
                        Label("Tagesplan hier erstellen", systemImage: "sparkles")
                    }
                    Toggle("Sprache", isOn: $voiceEnabled)
                }
            }
            .navigationTitle("Kraft + Dehnen")
        }
    }

    private var minutes: Int {
        max(1, connectivity.items.reduce(0) { $0 + $1.estimatedSeconds } / 60)
    }
}

struct WatchPlayerView: View {
    let items: [PlanItem]
    let focus: String

    @Environment(\.dismiss) private var dismiss
    @StateObject private var engine: WorkoutEngine
    @StateObject private var workout = WatchWorkoutSession()

    @State private var showExit = false
    @State private var finished = false
    @State private var durationSeconds = 0
    @State private var crown: Double = 0

    init(items: [PlanItem], focus: String) {
        self.items = items
        self.focus = focus
        _engine = StateObject(wrappedValue: WorkoutEngine(items: items))
    }

    var body: some View {
        Group {
            if finished {
                finishedView
            } else if let step = engine.currentStep {
                stepView(step)
            } else {
                ProgressView()
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            if !finished {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showExit = true
                    } label: {
                        Image(systemName: "xmark")
                    }
                }
            }
        }
        .confirmationDialog("Training beenden?", isPresented: $showExit, titleVisibility: .visible) {
            Button("Speichern") { engine.finish(completed: false) }
            Button("Verwerfen", role: .destructive) {
                engine.cancel()
                workout.finish(save: false)
                dismiss()
            }
            Button("Weiter", role: .cancel) {}
        }
        .onAppear {
            workout.start(focusName: focus)
            engine.start()
            crown = Double(engine.reps)
        }
        .onChange(of: showExit) { _, value in
            engine.isHeld = value
        }
        .onChange(of: engine.index) { _, _ in
            crown = Double(engine.reps)
        }
        .onChange(of: crown) { _, value in
            engine.reps = Int(value.rounded())
        }
        .onChange(of: engine.isFinished) { _, done in
            if done { complete() }
        }
    }

    // MARK: Ansichten

    @ViewBuilder
    private func stepView(_ step: WorkoutStep) -> some View {
        if step.isRest {
            restView()
        } else {
            workView(step)
        }
    }

    @ViewBuilder
    private func workView(_ step: WorkoutStep) -> some View {
        let item = engine.items[step.itemIndex]

        VStack(spacing: 4) {
            Text(item.exercise.name)
                .font(.headline)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            Text("Satz \(step.setNo)/\(item.sets)")
                .font(.caption2)
                .foregroundStyle(.secondary)

            if item.exercise.isTimed {
                Text(timeString(engine.remaining))
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                HStack {
                    Button {
                        engine.togglePause()
                    } label: {
                        Image(systemName: engine.paused ? "play.fill" : "pause.fill")
                    }
                    Button {
                        engine.completeWork(skipped: true)
                    } label: {
                        Image(systemName: "forward.fill")
                    }
                }
            } else {
                Text("\(engine.reps)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .focusable()
                    .digitalCrownRotation($crown, from: 0, through: 200, by: 1,
                                          sensitivity: .medium, isContinuous: false,
                                          isHapticFeedbackEnabled: true)
                Text("Ziel \(item.target) · Krone dreht")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Button {
                    engine.completeWork(skipped: false)
                } label: {
                    Label("Satz fertig", systemImage: "checkmark")
                }
                .tint(.green)
            }

            if workout.heartRate > 0 {
                Label("\(workout.heartRate)", systemImage: "heart.fill")
                    .font(.caption2)
                    .foregroundStyle(.red)
            }
        }
    }

    @ViewBuilder
    private func restView() -> some View {
        VStack(spacing: 4) {
            Text("Pause")
                .font(.headline)
            Text(timeString(engine.remaining))
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .monospacedDigit()

            if let next = engine.nextWorkStep {
                let nextItem = engine.items[next.itemIndex]
                Text("Weiter: \(nextItem.exercise.name)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }

            HStack {
                Button {
                    engine.addRest(seconds: 15)
                } label: {
                    Text("+15")
                }
                Button {
                    engine.skipRest()
                } label: {
                    Image(systemName: "forward.fill")
                }
            }

            if workout.heartRate > 0 {
                Label("\(workout.heartRate)", systemImage: "heart.fill")
                    .font(.caption2)
                    .foregroundStyle(.red)
            }
        }
    }

    private var finishedView: some View {
        VStack(spacing: 6) {
            Image(systemName: "checkmark.seal.fill")
                .font(.largeTitle)
                .foregroundStyle(.green)
            Text("Geschafft!")
                .font(.headline)
            Text("Dauer \(timeString(durationSeconds))")
                .font(.caption2)
                .foregroundStyle(.secondary)
            if workout.activeEnergy > 0 {
                Text("\(workout.activeEnergy) kcal")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Button("Fertig") { dismiss() }
        }
    }

    // MARK: Abschluss

    private func complete() {
        guard !finished else { return }

        let entries = engine.entries
        if entries.isEmpty {
            workout.finish(save: false)
            dismiss()
            return
        }

        let start = engine.startDate
        durationSeconds = max(1, Int(engine.endDate.timeIntervalSince(start)))

        workout.finish(save: true)
        WatchConnectivityManager.shared.sendResults(focus: focus, start: start,
                                                    duration: durationSeconds, entries: entries)
        finished = true
    }
}
