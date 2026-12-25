import Foundation
import WatchConnectivity
import SwiftData

/// Verbindung zur Apple Watch: schickt Pläne und Ziele an die Watch und
/// übernimmt Ergebnisse, die auf der Watch trainiert wurden.
final class PhoneConnectivity: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = PhoneConnectivity()

    @Published var watchPaired = false
    @Published var watchInstalled = false

    private var container: ModelContainer?

    func configure(container: ModelContainer) {
        self.container = container
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    @discardableResult
    func sendPlan(_ items: [PlanItem], focus: String, targets: [String: Int]) -> Bool {
        guard WCSession.isSupported() else { return false }
        let session = WCSession.default
        guard session.activationState == .activated, session.isWatchAppInstalled else { return false }

        let plan: [[String: Any]] = items.map {
            ["id": $0.exercise.id, "sets": $0.sets, "target": $0.target]
        }
        let context: [String: Any] = [
            "focus": focus,
            "plan": plan,
            "targets": targets,
            "stamp": Date().timeIntervalSince1970
        ]
        do {
            try session.updateApplicationContext(context)
            return true
        } catch {
            return false
        }
    }

    private func refresh() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        let paired = session.isPaired
        let installed = session.isWatchAppInstalled
        DispatchQueue.main.async {
            self.watchPaired = paired
            self.watchInstalled = installed
        }
    }

    // MARK: WCSessionDelegate

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        refresh()
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func sessionWatchStateDidChange(_ session: WCSession) {
        refresh()
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let focus = userInfo["focus"] as? String,
              let rows = userInfo["results"] as? [[String: Any]] else { return }

        let duration = userInfo["duration"] as? Int ?? 0
        let startStamp = userInfo["start"] as? Double ?? Date().timeIntervalSince1970
        let start = Date(timeIntervalSince1970: startStamp)

        var parsed: [WorkoutRecorder.Entry] = []
        for row in rows {
            guard let id = row["id"] as? String,
                  let exercise = ExerciseLibrary.byID(id),
                  let values = row["values"] as? [Int] else { continue }
            let target = row["target"] as? Int ?? exercise.defaultTarget
            let sets = row["sets"] as? Int ?? exercise.sets
            parsed.append(WorkoutRecorder.Entry(
                item: PlanItem(exercise: exercise, sets: sets, target: target),
                values: values))
        }

        let entries = parsed
        DispatchQueue.main.async {
            guard let container = self.container, !entries.isEmpty else { return }
            let context = ModelContext(container)
            WorkoutRecorder.save(entries: entries, focus: focus, duration: duration,
                                 start: start, in: context)
        }
    }
}
