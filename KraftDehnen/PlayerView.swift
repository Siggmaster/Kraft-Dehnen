import SwiftUI
import SwiftData
import UIKit

struct PlayerView: View {
    let plan: WorkoutPlan

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private enum Phase { case work, rest }

    @State private var index = 0
    @State private var setNumber = 1
    @State private var phase: Phase = .rest
    @State private var reps = 0
    @State private var secondsLeft = 10
    @State private var restTotal = 10
    @State private var finished = false
    @State private var startDate = Date()
    @State private var completedSets = 0
    @State private var results: [UUID: [Int]] = [:]
    @State private var adaptiveNotes: [String] = []
    @State private var summarySeconds = 0
    @State private var showQuit = false

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var items: [PlanItem] { plan.items }
    private var item: PlanItem { items[min(index, items.count - 1)] }

    private var progressValue: Double {
        if finished || items.isEmpty { return 1 }
        let part = Double(setNumber - 1) / Double(max(item.sets, 1))
        return (Double(index) + part) / Double(items.count)
    }

    var body: some View {
        VStack(spacing: 16) {
            header
            if finished {
                summaryView
            } else if phase == .rest {
                restView
            } else {
                workView
            }
        }
        .padding()
        .onReceive(ticker) { _ in tick() }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            startDate = Date()
            startRest(seconds: 10)
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .confirmationDialog("Training beenden?", isPresented: $showQuit, titleVisibility: .visible) {
            Button("Beenden und speichern") { finish() }
            Button("Beenden ohne Speichern", role: .destructive) { dismiss() }
            Button("Weiter trainieren", role: .cancel) { }
        }
    }

    // MARK: Bausteine

    private var header: some View {
        VStack(spacing: 8) {
            HStack {
                Button {
                    if finished { dismiss() } else { showQuit = true }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(plan.title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "xmark.circle.fill").font(.title2).opacity(0)
            }
            ProgressView(value: progressValue)
        }
    }

    private var setLabel: String {
        if item.exercise.perSide { return "Seite \(setNumber) von \(item.sets)" }
        if item.sets > 1 { return "Satz \(setNumber) von \(item.sets)" }
        return item.exercise.category.rawValue
    }

    private var workView: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: item.exercise.category.symbol)
                .font(.system(size: 64))
                .foregroundStyle(item.exercise.category.color)
            Text(item.exercise.name)
                .font(.title.bold())
                .multilineTextAlignment(.center)
            Text(setLabel)
                .foregroundStyle(.secondary)

            if item.exercise.timed {
                ZStack {
                    Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: CGFloat(secondsLeft) / CGFloat(max(item.target, 1)))
                        .stroke(item.exercise.category.color, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 1), value: secondsLeft)
                    Text("\(secondsLeft)")
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
                .frame(width: 200, height: 200)

                Button("Fertig ✓") { completeSet() }
                    .buttonStyle(.bordered)
            } else {
                HStack(spacing: 28) {
                    Button { if reps > 0 { reps -= 1 } } label: {
                        Image(systemName: "minus.circle.fill").font(.system(size: 52))
                    }
                    VStack {
                        Text("\(reps)")
                            .font(.system(size: 72, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("Ziel \(item.target)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Button { reps += 1 } label: {
                        Image(systemName: "plus.circle.fill").font(.system(size: 52))
                    }
                }

                Button {
                    completeSet()
                } label: {
                    Text("Satz abschließen")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }

            Text(item.exercise.how)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Spacer()

            Button("Übung überspringen") { skipExercise() }
                .font(.subheadline)
        }
    }

    private var restView: some View {
        VStack(spacing: 18) {
            Spacer()
            Text(completedSets == 0 ? "Mach dich bereit" : "Pause")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("\(secondsLeft)")
                .font(.system(size: 90, weight: .bold, design: .rounded))
                .monospacedDigit()
            ProgressView(value: Double(restTotal - secondsLeft), total: Double(max(restTotal, 1)))
                .padding(.horizontal, 40)

            VStack(spacing: 4) {
                Text("Als Nächstes")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(item.exercise.name)
                    .font(.title3.bold())
                Text(setLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 12)

            HStack(spacing: 16) {
                Button("+15 s") {
                    secondsLeft += 15
                    restTotal += 15
                }
                .buttonStyle(.bordered)
                Button("Weiter") { endRest() }
                    .buttonStyle(.borderedProminent)
            }
            Spacer()
        }
    }

    private var summaryView: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.green)
                Text("Geschafft!")
                    .font(.largeTitle.bold())
                HStack(spacing: 12) {
                    StatCard(title: "Dauer", value: "\(max(summarySeconds / 60, 1))", unit: "Min.", symbol: "clock.fill", color: .teal)
                    StatCard(title: "Sätze", value: "\(completedSets)", unit: "", symbol: "checkmark.circle.fill", color: .orange)
                }
                if !adaptiveNotes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Anpassungen für das nächste Mal")
                            .font(.headline)
                        ForEach(adaptiveNotes, id: \.self) { note in
                            Text("• " + note).font(.subheadline)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
                }
                Button {
                    dismiss()
                } label: {
                    Text("Schließen")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
    }

    // MARK: Ablauf

    private func tick() {
        if finished || items.isEmpty { return }
        if phase == .rest {
            secondsLeft -= 1
            if secondsLeft <= 3 && secondsLeft > 0 { haptic(.light) }
            if secondsLeft <= 0 { endRest() }
        } else if item.exercise.timed {
            secondsLeft -= 1
            if secondsLeft <= 3 && secondsLeft > 0 { haptic(.light) }
            if secondsLeft <= 0 { completeSet() }
        }
    }

    private func startRest(seconds: Int) {
        phase = .rest
        secondsLeft = seconds
        restTotal = seconds
    }

    private func endRest() {
        phase = .work
        if item.exercise.timed {
            secondsLeft = item.target
        } else {
            reps = item.target
        }
        haptic(.medium)
    }

    private func completeSet() {
        let current = item
        let achieved = current.exercise.timed ? current.target : reps
        results[current.id, default: []].append(achieved)
        completedSets += 1

        if !current.exercise.timed {
            context.insert(SetRecord(exerciseID: current.exercise.id, date: Date(),
                                     reps: achieved, target: current.target))
        }

        let rest = current.exercise.category.restSeconds
        if setNumber < current.sets {
            setNumber += 1
            startRest(seconds: rest)
        } else if index < items.count - 1 {
            index += 1
            setNumber = 1
            startRest(seconds: rest)
        } else {
            finish()
        }
        haptic(.heavy)
    }

    private func skipExercise() {
        if index < items.count - 1 {
            index += 1
            setNumber = 1
            startRest(seconds: 10)
        } else {
            finish()
        }
    }

    private func finish() {
        if finished { return }
        summarySeconds = Int(Date().timeIntervalSince(startDate))
        adaptiveNotes = adaptTargets()
        if completedSets > 0 {
            context.insert(SessionRecord(date: Date(), title: plan.title,
                                         seconds: summarySeconds, sets: completedSets))
        }
        try? context.save()
        finished = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// Einfacher adaptiver Trainer für Wiederholungsübungen
    private func adaptTargets() -> [String] {
        var notes: [String] = []
        for planItem in items {
            let exercise = planItem.exercise
            guard exercise.category == .kraft, !exercise.timed,
                  let list = results[planItem.id], list.count == planItem.sets else { continue }

            let target = planItem.target
            if list.allSatisfy({ $0 >= target + 2 }) {
                let newTarget = target + 2
                TargetStore.set(newTarget, forID: exercise.id)
                notes.append("\(exercise.name): Ziel steigt auf \(newTarget) Wdh.")
            } else {
                let average = Double(list.reduce(0, +)) / Double(list.count)
                if average <= Double(target) - 3 {
                    let newTarget = max(4, target - 2)
                    TargetStore.set(newTarget, forID: exercise.id)
                    notes.append("\(exercise.name): Ziel sinkt auf \(newTarget) Wdh. Leichtere Variante: \(exercise.easier)")
                }
            }
        }
        return notes
    }

    private func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}
