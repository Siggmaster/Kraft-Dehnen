import SwiftUI

struct TrainingView: View {
    @State private var focus: Focus = .ganzkoerper
    @State private var minutes = 30
    @State private var shuffle = 0
    @State private var activePlan: WorkoutPlan?

    private let durations = [15, 30, 45]

    var body: some View {
        let seed = "mix-\(shuffle)"
        let items = WorkoutGenerator.generate(focus: focus, minutes: minutes, seed: seed)
        let plan = WorkoutPlan(title: focus.rawValue, items: items)

        NavigationStack {
            List {
                Section("Schwerpunkt") {
                    Picker("Schwerpunkt", selection: $focus) {
                        ForEach(Focus.allCases) { f in
                            Text(f.rawValue).tag(f)
                        }
                    }
                    Picker("Dauer", selection: $minutes) {
                        ForEach(durations, id: \.self) { d in
                            Text("\(d) Min.").tag(d)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Button {
                        shuffle += 1
                    } label: {
                        Label("Andere Übungen", systemImage: "shuffle")
                    }
                }

                ForEach(Category.allCases) { category in
                    let part = items.filter { $0.exercise.category == category }
                    if !part.isEmpty {
                        Section {
                            ForEach(part) { item in
                                HStack {
                                    Text(item.exercise.name)
                                    Spacer()
                                    Text(summary(for: item))
                                        .foregroundStyle(.secondary)
                                        .font(.subheadline)
                                }
                            }
                        } header: {
                            Label(category.rawValue, systemImage: category.symbol)
                                .foregroundStyle(category.color)
                        }
                    }
                }

                Section {
                    Text("Geplante Dauer: ca. \(plan.minutes) Min.")
                        .foregroundStyle(.secondary)
                    Button {
                        activePlan = plan
                    } label: {
                        Text("Training starten")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(items.isEmpty)
                }
            }
            .navigationTitle("Training")
        }
        .fullScreenCover(item: $activePlan) { plan in
            PlayerView(plan: plan)
        }
    }

    private func summary(for item: PlanItem) -> String {
        if item.exercise.perSide {
            return "2 Seiten × \(item.target) \(item.exercise.unit)"
        }
        if item.sets == 1 {
            return "\(item.target) \(item.exercise.unit)"
        }
        return "\(item.sets) × \(item.target) \(item.exercise.unit)"
    }
}
