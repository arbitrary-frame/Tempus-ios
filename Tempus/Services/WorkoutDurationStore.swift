//
//  WorkoutDurationStore.swift
//  Tempus
//
//  How long each live-logged workout took, keyed by workout ID. Kept in UserDefaults
//  (like deload weeks) so the database schema doesn't change. Workouts logged for a
//  past date, or before this was added, have no duration.
//

import Foundation

enum WorkoutDurationStore {
    private static let key = "workoutDurations"
    private static var defaults: UserDefaults { .standard }

    /// Seconds, keyed by workout UUID string
    static var all: [String: Double] {
        defaults.dictionary(forKey: key) as? [String: Double] ?? [:]
    }

    static func duration(for workoutID: UUID) -> TimeInterval? {
        all[workoutID.uuidString]
    }

    static func setDuration(_ seconds: TimeInterval?, for workoutID: UUID) {
        var durations = all
        durations[workoutID.uuidString] = seconds
        defaults.set(durations, forKey: key)
    }
}
