//
//  GoalProgressWidget.swift
//  TempusWidget
//
//  Created by Ronak Pattani on 01/10/2025.
//

import SwiftUI
import WidgetKit

struct GoalProgressWidget: Widget {
    let kind: String = "GoalProgressWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WorkoutStatsProvider()) { entry in
            GoalProgressWidgetView(entry: entry)
                .containerBackground(Color.cardBackground, for: .widget)
        }
        .configurationDisplayName("Workout Goal")
        .description("Track progress towards your weekly workout goal")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

struct GoalProgressWidgetView: View {
    let entry: WorkoutStatsEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            GoalProgressLockScreenRing(entry: entry)
        default:
            WidgetGoalRing(entry: entry, lineWidth: 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .widgetURL(URL(string: "tempus://workouts"))
        }
    }
}

/// Lock Screen: a ring filling towards the weekly goal with "2/3" in the middle.
/// Lock Screen widgets are drawn in the system's vibrant style, so this relies on
/// shape and contrast rather than colour.
struct GoalProgressLockScreenRing: View {
    let entry: WorkoutStatsEntry

    var body: some View {
        Gauge(value: entry.progress) {
            Image(systemName: "figure.strengthtraining.traditional")
        } currentValueLabel: {
            if entry.goalMet {
                VStack(spacing: -2) {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                    Text("\(entry.workoutsCompleted)")
                        .font(.metric(.body))
                }
            } else {
                Text("\(entry.workoutsCompleted)/\(entry.weeklyGoal)")
                    .font(.metric(.body))
                    .minimumScaleFactor(0.6)
            }
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
        .widgetURL(URL(string: "tempus://workouts"))
        .accessibilityLabel("\(entry.workoutsCompleted) of \(entry.weeklyGoal) workouts this week")
    }
}

#Preview("Lock Screen", as: .accessoryCircular) {
    GoalProgressWidget()
} timeline: {
    WorkoutStatsEntry(date: Date(), workoutsCompleted: 2, weeklyGoal: 3, exercisesThisWeek: 8, totalWeightThisWeek: 1250, totalWeightLastWeek: nil)
    WorkoutStatsEntry(date: Date(), workoutsCompleted: 3, weeklyGoal: 3, exercisesThisWeek: 12, totalWeightThisWeek: 1850, totalWeightLastWeek: nil)
}

#Preview(as: .systemSmall) {
    GoalProgressWidget()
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
        exercisesThisWeek: 12,
        setsThisWeek: 36,
        totalWeightThisWeek: 1850.0,
        totalWeightLastWeek: nil
    )
}
