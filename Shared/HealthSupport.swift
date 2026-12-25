import Foundation
import HealthKit

extension TrainingFocus {
    /// Aktivitätstyp, mit dem das Training in Apple Health erscheint.
    var healthActivity: HKWorkoutActivityType {
        switch self {
        case .ganzkoerper: return .functionalStrengthTraining
        case .kraft: return .traditionalStrengthTraining
        case .dehnen: return .flexibility
        case .yoga: return .yoga
        case .mobility: return .preparationAndRecovery
        }
    }
}

func healthActivity(forFocusName name: String) -> HKWorkoutActivityType {
    TrainingFocus(rawValue: name)?.healthActivity ?? .functionalStrengthTraining
}
