import Foundation
import HealthKit

/// Schreibt abgeschlossene Trainings als Workout in Apple Health (nur Schreibzugriff).
final class HealthRecorder {
    static let shared = HealthRecorder()

    private let store = HKHealthStore()

    private enum HealthError: Error {
        case failed
    }

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    var isAuthorized: Bool {
        store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized
    }

    func requestAuthorization() async -> Bool {
        guard isAvailable else { return false }
        let share: Set<HKSampleType> = [HKObjectType.workoutType()]
        let read: Set<HKObjectType> = []
        do {
            try await store.requestAuthorization(toShare: share, read: read)
            return isAuthorized
        } catch {
            return false
        }
    }

    func saveWorkout(focusName: String, start: Date, end: Date) async -> Bool {
        guard isAvailable else { return false }
        if store.authorizationStatus(for: HKObjectType.workoutType()) == .notDetermined {
            _ = await requestAuthorization()
        }
        guard isAuthorized else { return false }

        let config = HKWorkoutConfiguration()
        config.activityType = healthActivity(forFocusName: focusName)
        config.locationType = .indoor

        let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())

        do {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.beginCollection(withStart: start) { ok, error in
                    if let error { c.resume(throwing: error) }
                    else if !ok { c.resume(throwing: HealthError.failed) }
                    else { c.resume() }
                }
            }
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.endCollection(withEnd: end) { ok, error in
                    if let error { c.resume(throwing: error) }
                    else if !ok { c.resume(throwing: HealthError.failed) }
                    else { c.resume() }
                }
            }
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.finishWorkout { workout, error in
                    if let error { c.resume(throwing: error) }
                    else if workout == nil { c.resume(throwing: HealthError.failed) }
                    else { c.resume() }
                }
            }
            return true
        } catch {
            return false
        }
    }
}
