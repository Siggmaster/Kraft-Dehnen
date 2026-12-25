import Foundation
import SwiftData

struct TargetChange: Identifiable {
    let id = UUID()
    let name: String
    let text: String
}

/// Speichert eine abgeschlossene Einheit (vom iPhone oder von der Watch) und passt die Ziele an.
enum WorkoutRecorder {
    struct Entry {
        let item: PlanItem
        let values: [Int]
    }

    @discardableResult
    static func save(entries: [Entry], focus: String, duration: Int, start: Date,
                     in context: ModelContext) -> [TargetChange] {
        context.insert(WorkoutSession(date: start, durationSeconds: duration, focus: focus))

        let existing = (try? context.fetch(FetchDescriptor<ExerciseTarget>())) ?? []
        var changes: [TargetChange] = []

        for entry in entries {
            let exercise = entry.item.exercise
            context.insert(ExerciseLog(exerciseID: exercise.id,
                                       value: entry.values.max() ?? 0,
                                       target: entry.item.target))

            guard exercise.category == .kraft else { continue }
            let newTarget = AdaptiveTrainer.adaptedTarget(for: exercise,
                                                          target: entry.item.target,
                                                          values: entry.values)
            guard newTarget != entry.item.target else { continue }

            if let row = existing.first(where: { $0.exerciseID == exercise.id }) {
                row.target = newTarget
            } else {
                context.insert(ExerciseTarget(exerciseID: exercise.id, target: newTarget))
            }
            changes.append(TargetChange(name: exercise.name,
                                        text: "\(entry.item.target) → \(newTarget) \(exercise.unit)"))
        }

        try? context.save()
        return changes
    }
}
