import Foundation
import SwiftData

/// Eine abgeschlossene Trainingseinheit.
@Model
final class WorkoutSession {
    var date: Date
    var durationSeconds: Int
    var focus: String

    init(date: Date = Date(), durationSeconds: Int, focus: String) {
        self.date = date
        self.durationSeconds = durationSeconds
        self.focus = focus
    }
}

/// Bestes Ergebnis einer Übung in einer Einheit (Wiederholungen oder Sekunden).
@Model
final class ExerciseLog {
    var exerciseID: String
    var date: Date
    var value: Int
    var target: Int

    init(exerciseID: String, date: Date = Date(), value: Int, target: Int) {
        self.exerciseID = exerciseID
        self.date = date
        self.value = value
        self.target = target
    }
}

/// Aktuelles, vom adaptiven Trainer angepasstes Ziel einer Übung.
@Model
final class ExerciseTarget {
    @Attribute(.unique) var exerciseID: String
    var target: Int

    init(exerciseID: String, target: Int) {
        self.exerciseID = exerciseID
        self.target = target
    }
}
