import Foundation
import WatchConnectivity

/// Empfängt Plan und Ziele vom iPhone und schickt Ergebnisse zurück.
final class WatchConnectivityManager: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = WatchConnectivityManager()

    @Published var focus = ""
    @Published var items: [PlanItem] = []

    private var targets: [String: Int] = [:]
    private let storeKey = "lastPlanContext"

    override init() {
        super.init()
        if let stored = UserDefaults.standard.dictionary(forKey: storeKey) {
            apply(stored, store: false)
        }
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Erstellt einen Tagesplan direkt auf der Watch (ohne iPhone).
    func useLocalPlan() {
        let todayFocus = TrainingFocus.forToday()
        items = Planner.plan(focus: todayFocus, minutes: 30, targets: targets,
                             seed: Planner.seed(shuffle: 0))
        focus = todayFocus.rawValue
    }

    func sendResults(focus: String, start: Date, duration: Int,
                     entries: [(item: PlanItem, values: [Int])]) {
        guard WCSession.isSupported() else { return }
        let rows: [[String: Any]] = entries.map {
            [
                "id": $0.item.exercise.id,
                "sets": $0.item.sets,
                "target": $0.item.target,
                "values": $0.values
            ]
        }
        let info: [String: Any] = [
            "focus": focus,
            "start": start.timeIntervalSince1970,
            "duration": duration,
            "results": rows
        ]
        WCSession.default.transferUserInfo(info)
    }

    private func apply(_ context: [String: Any], store: Bool) {
        guard let rows = context["plan"] as? [[String: Any]] else { return }
        let newFocus = context["focus"] as? String ?? "Training"
        let newTargets = context["targets"] as? [String: Int] ?? [:]

        var parsed: [PlanItem] = []
        for row in rows {
            guard let id = row["id"] as? String, let exercise = ExerciseLibrary.byID(id) else { continue }
            let sets = row["sets"] as? Int ?? exercise.sets
            let target = row["target"] as? Int ?? exercise.defaultTarget
            parsed.append(PlanItem(exercise: exercise, sets: sets, target: target))
        }
        let newItems = parsed

        if store {
            UserDefaults.standard.set(context, forKey: storeKey)
        }
        DispatchQueue.main.async {
            self.focus = newFocus
            self.targets = newTargets
            self.items = newItems
        }
    }

    // MARK: WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        let received = session.receivedApplicationContext
        if !received.isEmpty {
            apply(received, store: true)
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        apply(applicationContext, store: true)
    }
}
