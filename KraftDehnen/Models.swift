import Foundation
import SwiftData
import SwiftUI

// MARK: - Kategorien

enum Category: String, CaseIterable, Identifiable {
    case kraft = "Kraft"
    case yoga = "Yoga"
    case dehnen = "Dehnen"
    case mobility = "Mobility"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .kraft: return "figure.strengthtraining.traditional"
        case .yoga: return "figure.yoga"
        case .dehnen: return "figure.flexibility"
        case .mobility: return "figure.cooldown"
        }
    }

    var color: Color {
        switch self {
        case .kraft: return .orange
        case .yoga: return .purple
        case .dehnen: return .teal
        case .mobility: return .blue
        }
    }

    /// Pause nach einem Satz (Sekunden)
    var restSeconds: Int {
        self == .kraft ? 30 : 10
    }
}

enum Region: String {
    case upper, lower, core, full

    var title: String {
        switch self {
        case .upper: return "Oberkörper"
        case .lower: return "Unterkörper"
        case .core: return "Rumpf"
        case .full: return "Ganzkörper"
        }
    }
}

// MARK: - Übung

struct Exercise: Identifiable, Hashable {
    let id: String
    let name: String
    let category: Category
    let region: Region
    let muscles: String
    /// true = Zeitübung (Sekunden), false = Wiederholungen
    let timed: Bool
    /// true = Sätze sind die zwei Körperseiten
    let perSide: Bool
    let defaultTarget: Int
    let sets: Int
    let how: String
    let mistakes: String
    let easier: String
    let harder: String

    var unit: String { timed ? "Sek." : "Wdh." }
}

// MARK: - Trainingsplan

struct PlanItem: Identifiable {
    let id = UUID()
    let exercise: Exercise
    let sets: Int
    let target: Int

    /// Geschätzte Dauer inklusive Pausen
    var seconds: Double {
        let work = exercise.timed ? Double(target) : Double(target) * 3.0
        return Double(sets) * (work + Double(exercise.category.restSeconds))
    }
}

struct WorkoutPlan: Identifiable {
    let id = UUID()
    let title: String
    let items: [PlanItem]

    var minutes: Int {
        Int((items.reduce(0) { $0 + $1.seconds } / 60.0).rounded())
    }
}

// MARK: - Gespeicherte Daten (SwiftData)

@Model
final class SetRecord {
    var exerciseID: String
    var date: Date
    var reps: Int
    var target: Int

    init(exerciseID: String, date: Date, reps: Int, target: Int) {
        self.exerciseID = exerciseID
        self.date = date
        self.reps = reps
        self.target = target
    }
}

@Model
final class SessionRecord {
    var date: Date
    var title: String
    var seconds: Int
    var sets: Int

    init(date: Date, title: String, seconds: Int, sets: Int) {
        self.date = date
        self.title = title
        self.seconds = seconds
        self.sets = sets
    }
}

// MARK: - Adaptive Ziele (leicht, in UserDefaults)

enum TargetStore {
    private static let key = "exerciseTargets"

    static func target(for exercise: Exercise) -> Int {
        let dict = UserDefaults.standard.dictionary(forKey: key) as? [String: Int] ?? [:]
        return dict[exercise.id] ?? exercise.defaultTarget
    }

    static func set(_ value: Int, forID id: String) {
        var dict = UserDefaults.standard.dictionary(forKey: key) as? [String: Int] ?? [:]
        dict[id] = value
        UserDefaults.standard.set(dict, forKey: key)
    }
}
