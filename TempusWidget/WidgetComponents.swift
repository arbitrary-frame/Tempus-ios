//
//  WidgetComponents.swift
//  TempusWidget
//
//  Pieces shared by the Home Screen widgets. They use the app's design tokens
//  (DesignSystem.swift) so widgets match the goal card on the Workouts tab.
//
//  In clear and tinted Home Screens the system draws widgets in two tones: views marked
//  `widgetAccentable()` take the tint, everything else is white. Only the ring and icons
//  are accentable, so numbers stay readable.
//

import SwiftUI
import WidgetKit

/// Ring filling towards the weekly goal; green with a tick once it's met
struct WidgetGoalRing: View {
    let entry: WorkoutStatsEntry
    var lineWidth: CGFloat = 10

    private var tint: Color { entry.goalMet ? .positive : .widgetAccent }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.1), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: entry.progress)
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .widgetAccentable()

            VStack(spacing: 0) {
                if entry.goalMet {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(tint)
                        .widgetAccentable()
                }
                Text("\(entry.workoutsCompleted)/\(entry.weeklyGoal)")
                    .font(.metric(.title2))
                Text(entry.weeklyGoal == 1 ? "workout" : "workouts")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, lineWidth + Spacing.xxs)
        }
        .padding(lineWidth / 2)
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.workoutsCompleted) of \(entry.weeklyGoal) workouts this week")
    }
}

/// Volume change from last week: green when up, grey when down, as in the app
struct WidgetVolumeChange: View {
    let change: Double

    var body: some View {
        Text(TempusFormat.volumeChange(change))
            .font(.metric(.caption, weight: .semibold))
            .foregroundStyle(change > 0 ? AnyShapeStyle(Color.positive) : AnyShapeStyle(.secondary))
            .lineLimit(1)
            .accessibilityLabel("\(TempusFormat.volumeChange(change)) kilograms from last week")
    }
}

/// Small widget with one stat: icon at the top, number and label at the bottom
struct WidgetSingleStat: View {
    let icon: String
    let value: String
    let label: String
    var change: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(Color.widgetAccent)
                    .widgetAccentable()
                    .accessibilityHidden(true)
                Spacer(minLength: Spacing.xxs)
                if let change {
                    WidgetVolumeChange(change: change)
                }
            }

            Spacer(minLength: Spacing.xs)

            Text(value)
                .font(.metric(.largeTitle))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(label)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("This Week")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
