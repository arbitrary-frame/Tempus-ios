//
//  WorkoutLiveActivity.swift
//  TempusWidget
//
//  Lock Screen and Dynamic Island presentation of the workout in progress.
//  The timer is rendered by the system from `startedAt`, so it ticks without updates.
//

import ActivityKit
import SwiftUI
import WidgetKit

struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            LockScreenView(state: context.state, startedAt: context.attributes.startedAt)
                .widgetURL(WorkoutActivityLink.url)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.title2)
                        .foregroundStyle(Color.widgetAccent)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ElapsedTimer(startedAt: context.attributes.startedAt)
                        .font(.metric(.title3, weight: .semibold))
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.workoutName)
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.progressText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: "figure.strengthtraining.traditional")
                    .foregroundStyle(Color.widgetAccent)
            } compactTrailing: {
                ElapsedTimer(startedAt: context.attributes.startedAt)
                    .font(.caption.monospacedDigit())
                    .frame(maxWidth: 52)
            } minimal: {
                Image(systemName: "figure.strengthtraining.traditional")
                    .foregroundStyle(Color.widgetAccent)
            }
            .widgetURL(WorkoutActivityLink.url)
            .keylineTint(Color.widgetAccent)
        }
    }
}

/// Counts up from the start of the workout, updated by the system
private struct ElapsedTimer: View {
    let startedAt: Date

    var body: some View {
        Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
            .multilineTextAlignment(.trailing)
    }
}

private struct LockScreenView: View {
    let state: WorkoutActivityAttributes.ContentState
    let startedAt: Date

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.title)
                .foregroundStyle(Color.widgetAccent)
                .frame(width: 48, height: 48)
                .background(Color.widgetAccent.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(state.workoutName)
                    .font(.headline)
                    .lineLimit(1)
                Text(state.progressText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            ElapsedTimer(startedAt: startedAt)
                .font(.metric(.title2, weight: .semibold))
                .frame(maxWidth: 110, alignment: .trailing)
        }
        .padding(Spacing.md)
        .accessibilityElement(children: .combine)
    }
}
