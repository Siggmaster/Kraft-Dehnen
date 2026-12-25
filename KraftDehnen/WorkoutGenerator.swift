import Foundation

enum Focus: String, CaseIterable, Identifiable {
    case ganzkoerper = "Ganzkörper + Beweglichkeit"
    case oberkoerper = "Oberkörper"
    case unterkoerper = "Unterkörper"
    case core = "Rumpf"
    case yoga = "Yoga-Flow"
    case beweglichkeit = "Beweglichkeit"

    var id: String { rawValue }

    /// Regionen, die bei Kraft (und bevorzugt bei Yoga/Dehnen) berücksichtigt werden. Leer = alle.
    var regions: Set<Region> {
        switch self {
        case .oberkoerper: return [.upper]
        case .unterkoerper: return [.lower]
        case .core: return [.core]
        default: return []
        }
    }

    /// Zeitanteile der Bereiche
    var split: [(Category, Double)] {
        switch self {
        case .ganzkoerper, .oberkoerper, .unterkoerper, .core:
            return [(.mobility, 0.10), (.kraft, 0.55), (.yoga, 0.20), (.dehnen, 0.15)]
        case .yoga:
            return [(.mobility, 0.10), (.yoga, 0.75), (.dehnen, 0.15)]
        case .beweglichkeit:
            return [(.mobility, 0.30), (.dehnen, 0.40), (.yoga, 0.30)]
        }
    }
}

enum WorkoutGenerator {

    /// Stabiler Hash (Swift's hashValue ist pro Start zufällig).
    static func stableHash(_ text: String) -> UInt64 {
        var h: UInt64 = 5381
        for byte in text.utf8 {
            h = (h &* 33) &+ UInt64(byte)
        }
        return h
    }

    static func generate(focus: Focus, minutes: Int, seed: String) -> [PlanItem] {
        let totalSeconds = Double(minutes) * 60.0
        var items: [PlanItem] = []
        var usedRegions = Set<Region>()

        for (category, share) in focus.split {
            let budget = totalSeconds * share
            let pool = orderedPool(category: category, focus: focus, usedRegions: usedRegions, seed: seed)

            var spent = 0.0
            for exercise in pool {
                let item = PlanItem(exercise: exercise, sets: exercise.sets, target: TargetStore.target(for: exercise))
                if spent > 0 && spent + item.seconds > budget * 1.25 { continue }
                items.append(item)
                spent += item.seconds
                if category == .kraft { usedRegions.insert(exercise.region) }
                if spent >= budget { break }
            }
        }
        return items
    }

    private static func orderedPool(category: Category, focus: Focus, usedRegions: Set<Region>, seed: String) -> [Exercise] {
        let wanted = focus.regions
        var pool = ExerciseLibrary.all.filter { $0.category == category }

        if category == .kraft && !wanted.isEmpty {
            let filtered = pool.filter { wanted.contains($0.region) }
            if !filtered.isEmpty { pool = filtered }
        }

        func rank(_ e: Exercise) -> Int {
            if category == .kraft { return 0 }
            if !wanted.isEmpty { return wanted.contains(e.region) ? 0 : 2 }
            if category == .dehnen && !usedRegions.isEmpty {
                return (usedRegions.contains(e.region) || e.region == .full) ? 0 : 1
            }
            return 0
        }

        let sorted = pool.sorted { a, b in
            let ra = rank(a), rb = rank(b)
            if ra != rb { return ra < rb }
            return stableHash(a.id + seed) < stableHash(b.id + seed)
        }

        if category == .kraft && focus == .ganzkoerper {
            return interleave(sorted)
        }
        return sorted
    }

    /// Wechselt zwischen Unterkörper, Oberkörper, Rumpf und Ganzkörper.
    private static func interleave(_ list: [Exercise]) -> [Exercise] {
        let order: [Region] = [.lower, .upper, .core, .full]
        var buckets: [Region: [Exercise]] = [:]
        for e in list { buckets[e.region, default: []].append(e) }

        var result: [Exercise] = []
        var added = true
        while added {
            added = false
            for region in order {
                if var bucket = buckets[region], !bucket.isEmpty {
                    result.append(bucket.removeFirst())
                    buckets[region] = bucket
                    added = true
                }
            }
        }
        return result
    }
}
