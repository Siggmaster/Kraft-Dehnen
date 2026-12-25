import SwiftUI
import SwiftData
import Charts

struct FortschrittView: View {
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \ExerciseLog.date) private var logs: [ExerciseLog]

    @State private var selected = ""

    private var loggedExercises: [Exercise] {
        let ids = Set(logs.map { $0.exerciseID })
        return ExerciseLibrary.all.filter { ids.contains($0.id) }
    }

    private var effectiveID: String {
        if !selected.isEmpty, loggedExercises.contains(where: { $0.id == selected }) {
            return selected
        }
        return loggedExercises.first?.id ?? ""
    }

    private var weekMinutes: Int {
        Stats.lastSevenDays(sessions).reduce(0) { $0 + $1.minutes }
    }

    var body: some View {
        List {
            Section("Überblick") {
                LabeledContent("Serie", value: "\(Stats.streak(sessions)) Tage")
                LabeledContent("Einheiten gesamt", value: "\(sessions.count)")
                LabeledContent("Minuten (7 Tage)", value: "\(weekMinutes)")
            }

            Section("Wochenminuten") {
                Chart(Stats.lastSevenDays(sessions)) { day in
                    BarMark(
                        x: .value("Tag", day.date, unit: .day),
                        y: .value("Minuten", day.minutes)
                    )
                    .foregroundStyle(.orange)
                }
                .frame(height: 160)
            }

            Section("Verlauf pro Übung") {
                if loggedExercises.isEmpty {
                    Text("Noch keine Daten. Nach dem ersten Training erscheint hier Ihr Verlauf.")
                        .foregroundStyle(.secondary)
                } else {
                    Picker("Übung", selection: Binding(
                        get: { effectiveID },
                        set: { selected = $0 }
                    )) {
                        ForEach(loggedExercises) { exercise in
                            Text(exercise.name).tag(exercise.id)
                        }
                    }

                    let unit = ExerciseLibrary.byID(effectiveID)?.unit ?? ""
                    let data = logs.filter { $0.exerciseID == effectiveID }

                    Chart(data) { log in
                        LineMark(
                            x: .value("Datum", log.date),
                            y: .value(unit, log.value)
                        )
                        PointMark(
                            x: .value("Datum", log.date),
                            y: .value(unit, log.value)
                        )
                    }
                    .frame(height: 200)
                }
            }
        }
        .navigationTitle("Fortschritt")
    }
}
