//
//  ExercisesWidget.swift
//  TempusWidget
//
//  Created by Ronak Pattani on 01/10/2025.
//

import SwiftUI
import WidgetKit

struct ExercisesWidget: Widget {
    let kind: String = "ExercisesWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WorkoutStatsProvider()) { entry in
            ExercisesWidgetView(entry: entry)
                .containerBackground(Color.cardBackground, for: .widget)
        }
        .configurationDisplayName("Exercises This Week")
        .description("Number of exercises completed this week")
        .supportedFamilies([.systemSmall])
    }
}

struct ExercisesWidgetView: View {
    let entry: WorkoutStatsEntry

    var body: some View {
        WidgetSingleStat(
            icon: "list.bullet.clipboard.fill",
            value: "\(entry.exercisesThisWeek)",
            label: entry.exercisesThisWeek == 1 ? "Exercise" : "Exercises"
        )
        .widgetURL(URL(string: "tempus://workouts"))
    }
}

#Preview(as: .systemSmall) {
    ExercisesWidget()
} timeline: {
    WorkoutStatsEntry(
        date: Date(),
        workoutsCompleted: 2,
        weeklyGoal: 3,
        exercisesThisWeek: 8,
        setsThisWeek: 24,
        totalWeightThisWeek: 1250.0,
        totalWeightLastWeek: nil
    )
    WorkoutStatsEntry(
        date: Date(),
        workoutsCompleted: 3,
        weeklyGoal: 3,
        exercisesThisWeek: 15,
        setsThisWeek: 45,
        totalWeightThisWeek: 1850.0,
        totalWeightLastWeek: nil
    )
}
