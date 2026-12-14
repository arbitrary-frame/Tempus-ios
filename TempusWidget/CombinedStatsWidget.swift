//
//  CombinedStatsWidget.swift
//  TempusWidget
//
//  Created by Ronak Pattani on 01/10/2025.
//

import SwiftUI
import WidgetKit

struct CombinedStatsWidget: Widget {
    let kind: String = "CombinedStatsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WorkoutStatsProvider()) { entry in
            CombinedStatsWidgetView(entry: entry)
                .containerBackground(Color.cardBackground, for: .widget)
        }
        .configurationDisplayName("Weekly Stats")
        .description("Your weekly goal with volume, sets and exercises")
        .supportedFamilies([.systemMedium])
    }
}

/// Same layout as the goal card on the Workouts tab: ring beside volume, sets and exercises
struct CombinedStatsWidgetView: View {
    let entry: WorkoutStatsEntry

    var body: some View {
        HStack(spacing: Spacing.lg) {
            WidgetGoalRing(entry: entry, lineWidth: 11)

            VStack(alignment: .leading, spacing: Spacing.xs) {
                stat(icon: "dumbbell.fill", value: "\(TempusFormat.volume(entry.totalWeightThisWeek)) kg", label: "Volume", change: entry.volumeChange)
                stat(icon: "square.stack.3d.up.fill", value: "\(entry.setsThisWeek)", label: entry.setsThisWeek == 1 ? "Set" : "Sets")
                stat(icon: "list.bullet.clipboard.fill", value: "\(entry.exercisesThisWeek)", label: entry.exercisesThisWeek == 1 ? "Exercise" : "Exercises")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .widgetURL(URL(string: "tempus://workouts"))
    }

    private func stat(icon: String, value: String, label: String, change: Double? = nil) -> some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(Color.widgetAccent)
                .widgetAccentable()
                .frame(width: 22)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                    Text(value)
                        .font(.metric(.headline))
                    if let change {
                        WidgetVolumeChange(change: change)
                    }
                }
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview(as: .systemMedium) {
    CombinedStatsWidget()
} timeline: {
    WorkoutStatsEntry(
        date: Date(),
        workoutsCompleted: 2,
        weeklyGoal: 3,
        exercisesThisWeek: 8,
        setsThisWeek: 24,
        totalWeightThisWeek: 1250.0,
        totalWeightLastWeek: 1000.0
    )
    WorkoutStatsEntry(
        date: Date(),
        workoutsCompleted: 3,
        weeklyGoal: 3,
        exercisesThisWeek: 15,
        setsThisWeek: 45,
        totalWeightThisWeek: 2450.0,
        totalWeightLastWeek: 2200.0
    )
}
