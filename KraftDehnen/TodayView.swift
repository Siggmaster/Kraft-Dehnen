import SwiftUI
import SwiftData

struct TodayView: View {
    @Query(sort: \SessionRecord.date, order: .reverse) private var sessions: [SessionRecord]
    @State private var activePlan: WorkoutPlan?

    private static var daySeed: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    private var streak: Int {
        let cal = Calendar.current
        let days = Set(sessions.map { cal.startOfDay(for: $0.date) })
        var day = cal.startOfDay(for: Date())
        if !days.contains(day) {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while days.contains(day) {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? Date.distantPast
        }
        return count
    }

    private var weekMinutes: Int {
        guard let interval = Calendar.current.dateInterval(of: .weekOfYear, for: Date()) else { return 0 }
        let seconds = sessions.filter { interval.contains($0.date) }.reduce(0) { $0 + $1.seconds }
        return seconds / 60
    }

    var body: some View {
        let items = WorkoutGenerator.generate(focus: .ganzkoerper, minutes: 30, seed: Self.daySeed)
        let plan = WorkoutPlan(title: "Ganzkörper + Beweglichkeit", items: items)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 12) {
                        StatCard(title: "Trainingsserie", value: "\(streak)", unit: streak == 1 ? "Tag" : "Tage", symbol: "flame.fill", color: .orange)
                        StatCard(title: "Diese Woche", value: "\(weekMinutes)", unit: "Min.", symbol: "clock.fill", color: .teal)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Dein Training heute")
                            .font(.headline)
                        Text(plan.title)
                            .font(.title2.bold())

                        ForEach(Category.allCases) { category in
                            let count = items.filter { $0.exercise.category == category }.count
                            if count > 0 {
                                let minutes = Int((items.filter { $0.exercise.category == category }
                                    .reduce(0.0) { $0 + $1.seconds } / 60.0).rounded())
                                HStack {
                                    Image(systemName: category.symbol)
                                        .foregroundStyle(category.color)
                                        .frame(width: 28)
                                    Text(category.rawValue)
                                    Spacer()
                                    Text("\(count) Übungen · ca. \(max(minutes, 1)) Min.")
                                        .foregroundStyle(.secondary)
                                        .font(.subheadline)
                                }
                            }
                        }

                        Button {
                            activePlan = plan
                        } label: {
                            Text("Training starten")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(items.isEmpty)
                    }
                    .padding()
                    .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))

                    if let last = sessions.first {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Letztes Training")
                                .font(.headline)
                            Text("\(last.title) · \(last.seconds / 60) Min. · \(last.date.formatted(date: .abbreviated, time: .shortened))")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Heute")
        }
        .fullScreenCover(item: $activePlan) { plan in
            PlayerView(plan: plan)
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let symbol: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol).foregroundStyle(color)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).font(.title.bold())
                Text(unit).font(.subheadline).foregroundStyle(.secondary)
            }
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }
}
