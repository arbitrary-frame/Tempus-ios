//
//  WorkoutActivityAttributes.swift
//  Tempus
//
//  Shared with the widget extension: the Live Activity shown on the Lock Screen and
//  in the Dynamic Island while a workout is in progress.
//

import ActivityKit
import Foundation

struct WorkoutActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var workoutName: String
        /// Sets with a weight or reps entered
        var loggedSets: Int
        var exerciseCount: Int
    }

    /// When logging began; the timer counts up from here
    var startedAt: Date
}

extension WorkoutActivityAttributes.ContentState {
    /// "6 sets · 3 exercises"
    var progressText: String {
        let sets = "\(loggedSets) set\(loggedSets == 1 ? "" : "s")"
        let exercises = "\(exerciseCount) exercise\(exerciseCount == 1 ? "" : "s")"
        return "\(sets) · \(exercises)"
    }
}

enum WorkoutActivityLink {
    /// Opens the workout in progress
    static let url = URL(string: "tempus://workout")!
}
