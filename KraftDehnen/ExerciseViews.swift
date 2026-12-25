import SwiftUI
import SwiftData

private struct ExerciseSection: Identifiable {
    let category: ExerciseCategory
    let items: [Exercise]
    var id: String { category.rawValue }
}

struct ExerciseListView: View {
    @State private var search = ""

    private var sections: [ExerciseSection] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return ExerciseCategory.allCases.compactMap { category in
            let items = ExerciseLibrary.all.filter { exercise in
                exercise.category == category &&
                (query.isEmpty ||
                 exercise.name.localizedCaseInsensitiveContains(query) ||
                 exercise.area.localizedCaseInsensitiveContains(query))
            }
            return items.isEmpty ? nil : ExerciseSection(category: category, items: items)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(sections) { section in
                    Section(section.category.rawValue) {
                        ForEach(section.items) { exercise in
                            NavigationLink(value: exercise) {
                                HStack(spacing: 12) {
                                    Image(systemName: exercise.category.symbol)
                                        .foregroundStyle(exercise.category.color)
                                        .frame(width: 28)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(exercise.name)
                                        Text(exercise.area)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Übungen")
            .searchable(text: $search, prompt: "Übung oder Muskelgruppe")
            .navigationDestination(for: Exercise.self) { exercise in
                ExerciseDetailView(exercise: exercise)
            }
        }
    }
}

struct ExerciseDetailView: View {
    let exercise: Exercise
    @Query private var targetRows: [ExerciseTarget]

    private var currentTarget: Int {
        targetRows.first(where: { $0.exerciseID == exercise.id })?.target ?? exercise.defaultTarget
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Spacer()
                    Image(systemName: exercise.category.symbol)
                        .font(.system(size: 72))
                        .foregroundStyle(exercise.category.color)
                        .padding(.vertical, 12)
                    Spacer()
                }
                LabeledContent("Kategorie", value: exercise.category.rawValue)
                LabeledContent("Bereich", value: exercise.area)
                LabeledContent("Aktuelles Ziel", value: exercise.targetText(currentTarget))
            }

            Section("Ausführung") { Text(exercise.howTo) }
            Section("Häufige Fehler") { Text(exercise.mistakes) }
            Section("Leichtere Variante") { Text(exercise.easier) }
            Section("Schwerere Variante") { Text(exercise.harder) }
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
