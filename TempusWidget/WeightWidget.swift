//
//  WeightWidget.swift
//  TempusWidget
//
//  Created by Ronak Pattani on 01/10/2025.
//

import SwiftUI
import WidgetKit

struct WeightWidget: Widget {
    let kind: String = "WeightWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WorkoutStatsProvider()) { entry in
            WeightWidgetView(entry: entry)
                .containerBackground(Color.cardBackground, for: .widget)
        }
        .configurationDisplayName("Volume This Week")
        .description("Total weight lifted this week")
        .supportedFamilies([.systemSmall])
    }
}

struct WeightWidgetView: View {
    let entry: WorkoutStatsEntry

    var body: some View {
        WidgetSingleStat(
            icon: "dumbbell.fill",
            value: "\(TempusFormat.volume(entry.totalWeightThisWeek)) kg",
            label: "Volume",
            change: entry.volumeChange
        )
        .widgetURL(URL(string: "tempus://workouts"))
    }
}

#Preview(as: .systemSmall) {
    WeightWidget()
} timeline: {
    WorkoutStatsEntry(
        date: Date(),
        workoutsCompleted: 2,
        weeklyGoal: 3,
        exercisesThisWeek: 8,
        setsThisWeek: 24,
        totalWeightThisWeek: 450.0,
        totalWeightLastWeek: 400.0
    )
    WorkoutStatsEntry(
        date: Date(),
        workoutsCompleted: 3,
        weeklyGoal: 3,
        exercisesThisWeek: 15,
        setsThisWeek: 45,
        totalWeightThisWeek: 1850.0,
        totalWeightLastWeek: 1600.0
    )
}
