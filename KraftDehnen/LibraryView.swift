import SwiftUI

struct LibraryView: View {
    @State private var search = ""
    @State private var selected: Category?

    private var filtered: [Exercise] {
        ExerciseLibrary.all.filter { e in
            (selected == nil || e.category == selected)
                && (search.isEmpty
                    || e.name.localizedCaseInsensitiveContains(search)
                    || e.muscles.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            filterChip(title: "Alle", category: nil)
                            ForEach(Category.allCases) { c in
                                filterChip(title: c.rawValue, category: c)
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))
                }

                ForEach(filtered) { e in
                    NavigationLink {
                        ExerciseDetailView(exercise: e)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: e.category.symbol)
                                .foregroundStyle(e.category.color)
                                .frame(width: 28)
                            VStack(alignment: .leading) {
                                Text(e.name)
                                Text(e.muscles)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Übungen")
            .searchable(text: $search, prompt: "Übung oder Muskel suchen")
        }
    }

    private func filterChip(title: String, category: Category?) -> some View {
        Button {
            selected = category
        } label: {
            Text(title)
                .font(.subheadline)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(selected == category ? Color.accentColor : Color.secondary.opacity(0.15),
                            in: Capsule())
                .foregroundStyle(selected == category ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
    }
}

struct ExerciseDetailView: View {
    let exercise: Exercise

    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: exercise.category.symbol)
                        .font(.largeTitle)
                        .foregroundStyle(exercise.category.color)
                    VStack(alignment: .leading) {
                        Text(exercise.category.rawValue + " · " + exercise.region.title)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(exercise.muscles)
                    }
                }
                LabeledContent("Standardziel") {
                    Text(targetText)
                }
            }
            Section("Ausführung") { Text(exercise.how) }
            Section("Häufige Fehler") { Text(exercise.mistakes) }
            Section("Varianten") {
                LabeledContent("Leichter") { Text(exercise.easier) }
                LabeledContent("Schwerer") { Text(exercise.harder) }
            }
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var targetText: String {
        if exercise.perSide { return "\(exercise.defaultTarget) \(exercise.unit) pro Seite" }
        if exercise.sets == 1 { return "\(exercise.defaultTarget) \(exercise.unit)" }
        return "\(exercise.sets) × \(exercise.defaultTarget) \(exercise.unit)"
    }
}
