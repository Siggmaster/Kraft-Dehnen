import SwiftUI
import SwiftData
import UIKit

struct PlayerView: View {
    let items: [PlanItem]
    let focusName: String

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @StateObject private var engine: WorkoutEngine
    @AppStorage("healthEnabled") private var healthEnabled = true

    private enum HealthState {
        case none, saving, saved, failed
    }

    @State private var showExit = false
    @State private var finished = false
    @State private var summary: [TargetChange] = []
    @State private var durationSeconds = 0
    @State private var healthState: HealthState = .none

    init(items: [PlanItem], focusName: String) {
        self.items = items
        self.focusName = focusName
        _engine = StateObject(wrappedValue: WorkoutEngine(items: items))
    }

    var body: some View {
        NavigationStack {
            Group {
                if finished {
                    finishedView
                } else if let step = engine.currentStep {
                    stepView(step)
                } else {
                    ProgressView()
                }
            }
            .navigationTitle(focusName)
            .navigationBarTitleDisplayMode(.inline)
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
                Button("Speichern und beenden") { engine.finish(completed: false) }
                Button("Verwerfen", role: .destructive) {
                    engine.cancel()
                    dismiss()
                }
                Button("Weiter trainieren", role: .cancel) {}
            }
        }
        .interactiveDismissDisabled()
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            engine.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            engine.cancel()
        }
        .onChange(of: showExit) { _, value in
            engine.isHeld = value
        }
        .onChange(of: engine.isFinished) { _, done in
            if done { complete() }
        }
    }

    // MARK: Ansichten

    @ViewBuilder
    private func stepView(_ step: WorkoutStep) -> some View {
        VStack(spacing: 16) {
            ProgressView(value: engine.progress)
            if step.isRest {
                restView()
            } else {
                workView(step)
            }
        }
        .padding()
    }

    @ViewBuilder
    private func workView(_ step: WorkoutStep) -> some View {
        let item = engine.items[step.itemIndex]
        let color = item.exercise.category.color

        VStack(spacing: 16) {
            Text(item.exercise.category.rawValue.uppercased())
                .font(.caption.bold())
                .foregroundStyle(color)
            Text(item.exercise.name)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Text("Satz \(step.setNo) von \(item.sets)")
                .foregroundStyle(.secondary)

            Image(systemName: item.exercise.category.symbol)
                .font(.system(size: 60))
                .foregroundStyle(color)
                .padding(.vertical, 8)

            if item.exercise.isTimed {
                Text(timeString(engine.remaining))
                    .font(.system(size: 72, weight: .bold, design: .rounded))
                    .monospacedDigit()
            } else {
                Text("Ziel: \(item.target) Wdh.")
                    .foregroundStyle(.secondary)
                HStack(spacing: 32) {
                    Button {
                        engine.reps = max(0, engine.reps - 1)
                        Haptics.tap()
                    } label: {
                        Image(systemName: "minus.circle.fill").font(.system(size: 52))
                    }
                    Text("\(engine.reps)")
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .frame(minWidth: 110)
                    Button {
                        engine.reps += 1
                        Haptics.tap()
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.system(size: 52))
                    }
                }
            }

            DisclosureGroup("Ausführung") {
                Text(item.exercise.howTo)
                    .font(.callout)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer()

            if item.exercise.isTimed {
                HStack(spacing: 12) {
                    Button {
                        engine.togglePause()
                    } label: {
                        Label(engine.paused ? "Weiter" : "Pause",
                              systemImage: engine.paused ? "play.fill" : "pause.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        engine.completeWork(skipped: true)
                    } label: {
                        Label("Überspringen", systemImage: "forward.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            } else {
                HStack(spacing: 12) {
                    Button {
                        engine.completeWork(skipped: true)
                    } label: {
                        Text("Überspringen").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        engine.completeWork(skipped: false)
                    } label: {
                        Label("Satz fertig", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            }
        }
    }

    @ViewBuilder
    private func restView() -> some View {
        VStack(spacing: 16) {
            Text("Pause")
                .font(.largeTitle.bold())
            Text(timeString(engine.remaining))
                .font(.system(size: 72, weight: .bold, design: .rounded))
                .monospacedDigit()

            if let next = engine.nextWorkStep {
                let nextItem = engine.items[next.itemIndex]
                VStack(spacing: 4) {
                    Text("Als Nächstes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(nextItem.exercise.name)
                        .font(.title3.bold())
                    Text("Satz \(next.setNo) von \(nextItem.sets) · \(nextItem.summary)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)
            }

            Spacer()

            HStack(spacing: 12) {
                Button {
                    engine.addRest(seconds: 15)
                } label: {
                    Label("+15 s", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button {
                    engine.skipRest()
                } label: {
                    Label("Weiter", systemImage: "forward.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
    }

    private var finishedView: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.green)
                    Text("Geschafft!")
                        .font(.largeTitle.bold())
                    Text("Dauer: \(timeString(durationSeconds))")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            if healthEnabled && healthState != .none {
                Section("Apple Health") {
                    switch healthState {
                    case .saving:
                        Label("Wird gespeichert …", systemImage: "heart")
                    case .saved:
                        Label("In Apple Health gespeichert", systemImage: "heart.fill")
                            .foregroundStyle(.red)
                    case .failed:
                        Label("Nicht gespeichert (Zugriff prüfen unter Einstellungen)", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    case .none:
                        EmptyView()
                    }
                }
            }

            if !summary.isEmpty {
                Section("Neue Ziele") {
                    ForEach(summary) { row in
                        LabeledContent(row.name, value: row.text)
                    }
                }
            }

            Section {
                Button {
                    dismiss()
                } label: {
                    Text("Fertig").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .listRowBackground(Color.clear)
            }
        }
    }

    // MARK: Abschluss

    private func complete() {
        guard !finished else { return }

        let entries = engine.entries.map { WorkoutRecorder.Entry(item: $0.item, values: $0.values) }
        if entries.isEmpty {
            dismiss()
            return
        }

        let start = engine.startDate
        let end = engine.endDate
        durationSeconds = max(1, Int(end.timeIntervalSince(start)))

        summary = WorkoutRecorder.save(entries: entries, focus: focusName,
                                       duration: durationSeconds, start: start, in: context)
        finished = true
        UIApplication.shared.isIdleTimerDisabled = false

        if healthEnabled {
            healthState = .saving
            let name = focusName
            Task {
                let ok = await HealthRecorder.shared.saveWorkout(focusName: name, start: start, end: end)
                await MainActor.run { healthState = ok ? .saved : .failed }
            }
        }
    }
}
