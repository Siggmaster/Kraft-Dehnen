import Foundation

struct PlanItem: Identifiable, Hashable {
    let id = UUID()
    let exercise: Exercise
    let sets: Int
    let target: Int

    var summary: String {
        "\(sets) × \(target) \(exercise.unit)"
    }

    /// Grobe Zeitschätzung in Sekunden (Arbeit + Pausen + Übergang).
    var estimatedSeconds: Int {
        let work = exercise.isTimed ? target : target * 3
        return sets * work + max(0, sets - 1) * exercise.restSeconds + 10
    }
}

/// Deterministischer Zufallsgenerator, damit der Tagesplan stabil bleibt.
struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &+ 0x9E3779B97F4A7C15
    }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

enum Planner {
    static func plan(focus: TrainingFocus, minutes: Int, targets: [String: Int], seed: Int) -> [PlanItem] {
        var rng = SeededRNG(seed: UInt64(truncatingIfNeeded: seed))

        var pools: [ExerciseCategory: [Exercise]] = [:]
        for category in ExerciseCategory.allCases {
            pools[category] = ExerciseLibrary.all
                .filter { $0.category == category }
                .shuffled(using: &rng)
        }

        func take(_ category: ExerciseCategory) -> PlanItem? {
            guard var pool = pools[category], !pool.isEmpty else { return nil }
            let exercise = pool.removeFirst()
            pools[category] = pool
            return makeItem(exercise, targets: targets)
        }

        var warmup: [PlanItem] = []
        var cooldown: [PlanItem] = []
        if focus.hasWarmupAndCooldown {
            if let item = take(.mobility) { warmup.append(item) }
            if let item = take(.dehnen) { cooldown.append(item) }
        }

        let reserved = (warmup + cooldown).reduce(0) { $0 + $1.estimatedSeconds }
        let budget = minutes * 60 - reserved

        var main: [PlanItem] = []
        var used = 0
        var misses = 0
        var step = 0
        let sequence = focus.mainSequence

        while misses < sequence.count * 2 && step < 80 {
            let category = sequence[step % sequence.count]
            step += 1
            guard let item = take(category) else {
                misses += 1
                continue
            }
            if used + item.estimatedSeconds <= budget {
                main.append(item)
                used += item.estimatedSeconds
                misses = 0
            } else {
                misses += 1
            }
        }

        return warmup + main + cooldown
    }

    static func makeItem(_ exercise: Exercise, targets: [String: Int]) -> PlanItem {
        let target = targets[exercise.id] ?? exercise.defaultTarget
        return PlanItem(exercise: exercise, sets: exercise.sets, target: target)
    }

    /// Tages-Seed: ändert sich täglich, außerdem mit jedem Klick auf „Andere Übungen“.
    static func seed(for date: Date = Date(), shuffle: Int) -> Int {
        let cal = Calendar.current
        let year = cal.component(.year, from: date)
        let day = cal.ordinality(of: .day, in: .year, for: date) ?? 1
        return year * 1000 + day + shuffle * 7919
    }
}

/// Adaptiver Trainer: alle geleisteten Sätze geschafft → Ziel steigt, unter 70 % → Ziel sinkt.
enum AdaptiveTrainer {
    static func adaptedTarget(for exercise: Exercise, target: Int, values: [Int]) -> Int {
        guard !values.isEmpty else { return target }
        let planned = max(1, target * values.count)
        let ratio = Double(values.reduce(0, +)) / Double(planned)
        let step = exercise.isTimed ? 5 : max(1, Int((Double(target) * 0.1).rounded()))

        var newTarget = target
        if ratio >= 1.0 {
            newTarget += step
        } else if ratio < 0.7 {
            newTarget -= step
        }
        return max(exercise.minTarget, min(newTarget, exercise.maxTarget))
    }
}

func timeString(_ seconds: Int) -> String {
    String(format: "%d:%02d", seconds / 60, seconds % 60)
}
