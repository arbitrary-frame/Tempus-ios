//
//  WorkoutStatsEntry.swift
//  TempusWidget
//
//  Created by Ronak Pattani on 01/10/2025.
//

import WidgetKit

struct WorkoutStatsEntry: TimelineEntry {
    let date: Date
    let workoutsCompleted: Int
    let weeklyGoal: Int
    let exercisesThisWeek: Int
    var setsThisWeek: Int = 0
    let totalWeightThisWeek: Double
    let totalWeightLastWeek: Double?

    var progress: Double {
        guard weeklyGoal > 0 else { return 0 }
        return min(Double(workoutsCompleted) / Double(weeklyGoal), 1.0)
    }

    var goalMet: Bool { workoutsCompleted >= weeklyGoal }

    /// Volume change from last week in kg. Nil with no workouts yet this week, nothing to compare, or no change.
    var volumeChange: Double? {
        guard workoutsCompleted > 0, let lastWeek = totalWeightLastWeek, lastWeek > 0 else { return nil }
        let change = totalWeightThisWeek - lastWeek
        return change.rounded() == 0 ? nil : change
    }
}
