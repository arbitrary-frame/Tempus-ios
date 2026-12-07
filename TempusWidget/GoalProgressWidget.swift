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
                .containerBackground(for: .widget) {
                    Color.clear
                }
        }
        .configurationDisplayName("Workout Goal")
        .description("Track progress towards your weekly workout goal")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

struct GoalProgressWidgetView: View {
    let entry: WorkoutStatsEntry
    @Environment(\.widgetRenderingMode) var renderingMode
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            GoalProgressLockScreenRing(entry: entry)
        default:
            homeScreenBody
        }
    }

    private var homeScreenBody: some View {
        VStack(spacing: 6) {
            Text("This Week")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Spacer()

            // Progress Ring
            ZStack {
                // Background ring
                Circle()
                    .stroke(
                        Color.secondary.opacity(0.2),
                        lineWidth: 6
                    )

                // Progress ring
                Circle()
                    .trim(from: 0, to: entry.progress)
                    .stroke(
                        entry.workoutsCompleted >= entry.weeklyGoal ? Color.positive : Color.widgetAccent,
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                // Center text
                VStack(spacing: 2) {
                    Text("\(entry.workoutsCompleted)")
                        .font(.system(.title, design: .rounded, weight: .bold).monospacedDigit())
                    Text("/\(entry.weeklyGoal)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 80)

            Text("Workouts")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding()
        .widgetURL(URL(string: "tempus://workouts"))
        .widgetAccentable()
    }
}

/// Lock Screen: a ring filling towards the weekly goal with "2/3" in the middle.
/// Lock Screen widgets are drawn in the system's vibrant style, so this relies on
/// shape and contrast rather than colour.
struct GoalProgressLockScreenRing: View {
    let entry: WorkoutStatsEntry

    private var goalMet: Bool { entry.workoutsCompleted >= entry.weeklyGoal }

    var body: some View {
        Gauge(value: entry.progress) {
            Image(systemName: "figure.strengthtraining.traditional")
        } currentValueLabel: {
            if goalMet {
                VStack(spacing: -2) {
                    Image(systemName: "checkmark")
                        .font(.system(.caption, weight: .bold))
                    Text("\(entry.workoutsCompleted)")
                        .font(.system(.body, design: .rounded, weight: .bold).monospacedDigit())
                }
            } else {
                Text("\(entry.workoutsCompleted)/\(entry.weeklyGoal)")
                    .font(.system(.body, design: .rounded, weight: .bold).monospacedDigit())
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
        totalWeightThisWeek: 1250.0,
        totalWeightLastWeek: nil
    )
    WorkoutStatsEntry(
        date: Date(),
        workoutsCompleted: 3,
        weeklyGoal: 3,
        exercisesThisWeek: 12,
        totalWeightThisWeek: 1850.0,
        totalWeightLastWeek: nil
    )
}
