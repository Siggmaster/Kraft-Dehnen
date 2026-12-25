import Foundation

struct DayMinutes: Identifiable {
    let date: Date
    let minutes: Int
    var id: Date { date }
}

enum Stats {
    static func streak(_ sessions: [WorkoutSession]) -> Int {
        let cal = Calendar.current
        let days = Set(sessions.map { cal.startOfDay(for: $0.date) })
        var day = cal.startOfDay(for: Date())
        if !days.contains(day) {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while days.contains(day) {
            count += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }

    static func lastSevenDays(_ sessions: [WorkoutSession]) -> [DayMinutes] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var result: [DayMinutes] = []
        for offset in stride(from: 6, through: 0, by: -1) {
            let day = cal.date(byAdding: .day, value: -offset, to: today) ?? today
            let seconds = sessions
                .filter { cal.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + $1.durationSeconds }
            result.append(DayMinutes(date: day, minutes: seconds / 60))
        }
        return result
    }
}
