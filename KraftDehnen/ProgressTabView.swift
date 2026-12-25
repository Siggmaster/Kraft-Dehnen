import SwiftUI
import SwiftData
import Charts

struct ProgressTabView: View {
    @Query(sort: \SetRecord.date) private var sets: [SetRecord]
    @Query(sort: \SessionRecord.date, order: .reverse) private var sessions: [SessionRecord]
    @State private var selectedID: String = ""

    private struct DayPoint: Identifiable {
        let id = UUID()
        let day: Date
        let reps: Int
    }

    /// Übungen mit gespeicherten Sätzen
    private var trackedExercises: [Exercise] {
        let ids = Set(sets.map { $0.exerciseID })
        return ExerciseLibrary.all.filter { ids.contains($0.id) }
    }

    private var currentID: String {
        if trackedExercises.contains(where: { $0.id == selectedID }) { return selectedID }
        return trackedExercises.first?.id ?? ""
    }

    private var points: [DayPoint] {
        let cal = Calendar.current
        var best: [Date: Int] = [:]
        for s in sets where s.exerciseID == currentID {
            let day = cal.startOfDay(for: s.date)
            best[day] = max(best[day] ?? 0, s.reps)
        }
        return best.keys.sorted().map { DayPoint(day: $0, reps: best[$0] ?? 0) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Gesamt") {
                    LabeledContent("Trainings") { Text("\(sessions.count)") }
                    LabeledContent("Trainingszeit") {
                        Text("\(sessions.reduce(0) { $0 + $1.seconds } / 60) Min.")
                    }
                    LabeledContent("Sätze") {
                        Text("\(sessions.reduce(0) { $0 + $1.sets })")
                    }
                }

                if trackedExercises.isEmpty {
                    Section {
                        Text("Sobald Sie ein Training mit Kraftübungen abgeschlossen haben, erscheint hier der Verlauf Ihrer besten Sätze.")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section("Bester Satz pro Tag") {
                        Picker("Übung", selection: Binding(
                            get: { currentID },
                            set: { selectedID = $0 }
                        )) {
                            ForEach(trackedExercises) { e in
                                Text(e.name).tag(e.id)
                            }
                        }

                        Chart(points) { p in
                            LineMark(x: .value("Tag", p.day, unit: .day), y: .value("Wdh.", p.reps))
                            PointMark(x: .value("Tag", p.day, unit: .day), y: .value("Wdh.", p.reps))
                        }
                        .frame(height: 200)
                        .padding(.vertical, 8)
                    }
                }

                if !sessions.isEmpty {
                    Section("Verlauf") {
                        ForEach(sessions.prefix(20)) { s in
                            VStack(alignment: .leading) {
                                Text(s.title)
                                Text("\(s.date.formatted(date: .abbreviated, time: .shortened)) · \(s.seconds / 60) Min. · \(s.sets) Sätze")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Fortschritt")
        }
    }
}
