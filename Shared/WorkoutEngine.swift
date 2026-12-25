import Foundation
import Combine

struct WorkoutStep {
    let itemIndex: Int
    let setNo: Int
    let isRest: Bool
    let seconds: Int
}

/// Gemeinsamer Trainingsablauf für iPhone und Apple Watch.
/// Muss vom Hauptthread aus benutzt werden (Timer läuft im Main-RunLoop).
final class WorkoutEngine: ObservableObject {
    let items: [PlanItem]
    let steps: [WorkoutStep]

    @Published private(set) var index = 0
    @Published private(set) var remaining = 0
    @Published var reps = 0
    @Published private(set) var paused = false
    @Published private(set) var isFinished = false

    private(set) var results: [Int: [Int]] = [:]
    private(set) var startDate = Date()
    private(set) var endDate = Date()

    /// Wird gesetzt, solange ein Dialog offen ist; der Timer pausiert dann.
    var isHeld = false

    private var timer: Timer?
    private var hasStarted = false

    init(items: [PlanItem]) {
        self.items = items
        self.steps = WorkoutEngine.buildSteps(items)
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: Zugriff

    var currentStep: WorkoutStep? {
        steps.indices.contains(index) ? steps[index] : nil
    }

    var currentItem: PlanItem? {
        guard let step = currentStep else { return nil }
        return items[step.itemIndex]
    }

    var nextWorkStep: WorkoutStep? {
        steps.indices.contains(index + 1) ? steps[index + 1] : nil
    }

    var progress: Double {
        steps.isEmpty ? 0 : Double(index) / Double(steps.count)
    }

    /// Ergebnisse je Übung (nur tatsächlich ausgeführte, nicht übersprungene Sätze).
    var entries: [(item: PlanItem, values: [Int])] {
        results.keys.sorted().compactMap { key in
            guard let values = results[key], !values.isEmpty else { return nil }
            return (item: items[key], values: values)
        }
    }

    // MARK: Steuerung

    func start() {
        guard !hasStarted, !steps.isEmpty else { return }
        hasStarted = true
        startDate = Date()
        enter(0)

        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func togglePause() {
        paused.toggle()
        Haptics.tap()
    }

    func addRest(seconds: Int) {
        guard currentStep?.isRest == true else { return }
        remaining += seconds
        Haptics.tap()
    }

    func skipRest() {
        guard currentStep?.isRest == true else { return }
        advance()
    }

    func completeWork(skipped: Bool) {
        guard let step = currentStep, !step.isRest else { return }
        let item = items[step.itemIndex]
        if !skipped {
            let value = item.exercise.isTimed ? item.target : reps
            results[step.itemIndex, default: []].append(value)
            Haptics.success()
        } else {
            Haptics.tap()
        }
        advance()
    }

    /// Beendet das Training. `completed` = true nur, wenn alle Schritte durchlaufen wurden.
    func finish(completed: Bool) {
        guard !isFinished else { return }
        timer?.invalidate()
        timer = nil
        endDate = Date()
        if completed {
            Haptics.success()
            SpeechCoach.shared.handle(.finished)
        } else {
            SpeechCoach.shared.stop()
        }
        isFinished = true
    }

    /// Bricht ab, ohne etwas zu speichern.
    func cancel() {
        timer?.invalidate()
        timer = nil
        SpeechCoach.shared.stop()
    }

    // MARK: Intern

    private func advance() {
        if index + 1 < steps.count {
            enter(index + 1)
        } else {
            finish(completed: true)
        }
    }

    private func enter(_ i: Int) {
        index = i
        paused = false
        let step = steps[i]
        let item = items[step.itemIndex]

        if step.isRest {
            remaining = step.seconds
            var next: PlanItem?
            var nextSet = 1
            if steps.indices.contains(i + 1) {
                let n = steps[i + 1]
                next = items[n.itemIndex]
                nextSet = n.setNo
            }
            SpeechCoach.shared.handle(.rest(seconds: step.seconds, next: next, nextSetNo: nextSet))
        } else {
            if item.exercise.isTimed {
                remaining = item.target
            } else {
                remaining = 0
                reps = item.target
            }
            SpeechCoach.shared.handle(.work(item, setNo: step.setNo, isFirst: i == 0))
        }
        Haptics.tap()
    }

    private func tick() {
        guard !isFinished, !paused, !isHeld, let step = currentStep else { return }
        guard step.isRest || items[step.itemIndex].exercise.isTimed else { return }
        guard remaining > 0 else { return }

        remaining -= 1
        if remaining == 0 {
            if step.isRest {
                advance()
            } else {
                completeWork(skipped: false)
            }
            return
        }
        if remaining <= 3 {
            Haptics.tap()
            SpeechCoach.shared.handle(.countdown(remaining))
        } else if !step.isRest && step.seconds >= 30 && remaining == step.seconds / 2 {
            SpeechCoach.shared.handle(.halfway)
        }
    }

    private static func buildSteps(_ items: [PlanItem]) -> [WorkoutStep] {
        var result: [WorkoutStep] = []
        for (i, item) in items.enumerated() {
            let sets = max(1, item.sets)
            for setNo in 1...sets {
                result.append(WorkoutStep(itemIndex: i, setNo: setNo, isRest: false,
                                          seconds: item.exercise.isTimed ? item.target : 0))
                let isLast = (i == items.count - 1) && setNo == sets
                if !isLast {
                    result.append(WorkoutStep(itemIndex: i, setNo: setNo, isRest: true,
                                              seconds: item.exercise.restSeconds))
                }
            }
        }
        return result
    }
}
