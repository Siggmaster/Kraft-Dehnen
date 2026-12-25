import SwiftUI

enum ExerciseCategory: String, CaseIterable, Identifiable, Hashable {
    case kraft = "Kraft"
    case yoga = "Yoga"
    case dehnen = "Dehnen"
    case mobility = "Mobility"

    var id: String { rawValue }

    /// Platzhalter-Symbol, bis Übungsanimationen vorhanden sind.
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
        case .dehnen: return .green
        case .mobility: return .blue
        }
    }
}

struct Exercise: Identifiable, Hashable {
    let id: String
    let name: String
    let category: ExerciseCategory
    let area: String
    let isTimed: Bool
    let defaultTarget: Int      // Wiederholungen oder Sekunden
    let sets: Int
    let howTo: String
    let mistakes: String
    let easier: String
    let harder: String

    var unit: String { isTimed ? "s" : "Wdh." }

    var restSeconds: Int { category == .kraft ? 45 : 10 }

    var minTarget: Int { max(isTimed ? 10 : 3, defaultTarget / 2) }
    var maxTarget: Int { defaultTarget * 3 }

    func targetText(_ target: Int) -> String {
        "\(sets) × \(target) \(unit)"
    }
}

enum TrainingFocus: String, CaseIterable, Identifiable {
    case ganzkoerper = "Ganzkörper"
    case kraft = "Kraft"
    case dehnen = "Dehnen"
    case yoga = "Yoga"
    case mobility = "Mobility"

    var id: String { rawValue }

    /// Kategorien, die im Hauptteil reihum verwendet werden.
    var mainSequence: [ExerciseCategory] {
        switch self {
        case .ganzkoerper: return [.kraft, .yoga, .kraft, .mobility, .kraft, .dehnen]
        case .kraft: return [.kraft]
        case .dehnen: return [.dehnen]
        case .yoga: return [.yoga, .dehnen]
        case .mobility: return [.mobility]
        }
    }

    var hasWarmupAndCooldown: Bool {
        self == .ganzkoerper || self == .kraft
    }

    /// Wochenplan für den Tab „Heute“.
    static func forToday(_ date: Date = Date()) -> TrainingFocus {
        let weekday = Calendar.current.component(.weekday, from: date) // 1 = Sonntag
        switch weekday {
        case 2: return .kraft
        case 3: return .mobility
        case 4: return .kraft
        case 5: return .dehnen
        case 6: return .ganzkoerper
        case 7: return .yoga
        default: return .dehnen
        }
    }
}
