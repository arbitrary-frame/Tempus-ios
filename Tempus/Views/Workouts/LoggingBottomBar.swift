//
//  LoggingBottomBar.swift
//  Tempus
//
//  Floating glass bar at the bottom of the logger: elapsed time, set progress, Add Exercise
//  and Finish. Plus the summary shown after finishing.
//

import SwiftUI

// MARK: - Bottom bar

struct LoggingBottomBar: View {
    /// When logging began; nil hides the timer (e.g. logging a past date)
    let startedAt: Date?
    /// Sets with a weight or reps entered
    let loggedSets: Int
    let exerciseCount: Int
    /// While typing the progress folds away; Add Exercise and Finish float above the keyboard
    var isCompact: Bool = false
    let canFinish: Bool
    let onAddExercise: () -> Void
    let onFinish: () -> Void

    @Namespace private var glass

    var body: some View {
        GlassEffectContainer(spacing: Spacing.sm) {
            HStack(spacing: Spacing.sm) {
                if isCompact {
                    Spacer()
                } else {
                    progressCapsule
                        .glassEffect(.regular, in: .capsule)
                        .glassEffectID("progress", in: glass)
                }

                // The same glass shapes in both states, so they morph into place
                Button(action: onAddExercise) {
                    Image(systemName: "plus")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 50, height: 50)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID("add", in: glass)
                .accessibilityLabel("Add exercise")

                Button(action: onFinish) {
                    Text("Finish")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, Spacing.lg)
                        .frame(height: 50)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                // Tinted glass doesn't dim when disabled, so grey it out explicitly
                .glassEffect(
                    .regular.tint(canFinish ? Color.accentColor : Color(uiColor: .systemGray3)).interactive(canFinish),
                    in: .capsule
                )
                .glassEffectID("finish", in: glass)
                .disabled(!canFinish)
            }
        }
        .padding(.horizontal, Spacing.md)
        // Keeps the row being typed in (and its ✓) clear of Finish
        .padding(.top, isCompact ? Spacing.xl : 0)
        .padding(.bottom, Spacing.xs)
    }

    private var progressCapsule: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let startedAt {
                TimelineView(.periodic(from: startedAt, by: 1)) { context in
                    Text(LoggingBottomBar.elapsedString(from: startedAt, to: context.date))
                        .font(.metric(.headline))
                        .contentTransition(.numericText())
                }
                .accessibilityLabel("Elapsed time")
            }

            Text(progressText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .contentTransition(.numericText(value: Double(loggedSets)))
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.xs)
        .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
    }

    /// "6 sets · 3 exercises"
    private var progressText: String {
        guard exerciseCount > 0 else { return "No exercises yet" }
        let sets = "\(loggedSets) set\(loggedSets == 1 ? "" : "s")"
        let exercises = "\(exerciseCount) exercise\(exerciseCount == 1 ? "" : "s")"
        return "\(sets) · \(exercises)"
    }

    /// "4:05" or "1:02:05"
    static func elapsedString(from start: Date, to now: Date) -> String {
        let total = max(0, Int(now.timeIntervalSince(start)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
            : String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - Summary

struct WorkoutSummary: Identifiable {
    let id = UUID()
    let name: String
    /// nil when the workout was logged for another day
    let duration: TimeInterval?
    let volume: Double
    let setCount: Int
    let exerciseCount: Int
    let personalRecords: [NewPersonalRecord]
    /// Set when this workout completed this week's goal
    var goalMet: GoalMet? = nil

    struct GoalMet {
        let workouts: Int
        let goal: Int
        let streak: Int
    }
}

/// Shown after saving a workout. Done closes it and the logger behind it.
struct WorkoutSummaryView: View {
    let summary: WorkoutSummary
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false

    private var hasRecords: Bool { !summary.personalRecords.isEmpty }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                VStack(spacing: Spacing.sm) {
                    Image(systemName: hasRecords ? "trophy.fill" : "checkmark.seal.fill")
                        .font(.system(size: 64, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                        .symbolEffect(.bounce, value: appeared)
                        .accessibilityHidden(true)

                    Text(hasRecords ? "New Personal Best!" : "Workout Complete")
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)

                    Text(summary.name)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, Spacing.xl)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: Spacing.sm), GridItem(.flexible(), spacing: Spacing.sm)], spacing: Spacing.sm) {
                    if let duration = summary.duration {
                        statTile(value: Self.durationString(duration), label: "Duration", icon: "timer")
                    }
                    statTile(value: "\(TempusFormat.volume(summary.volume)) kg", label: "Volume", icon: "scalemass.fill")
                    statTile(value: "\(summary.setCount)", label: summary.setCount == 1 ? "Set" : "Sets", icon: "square.stack.3d.up.fill")
                    statTile(value: "\(summary.exerciseCount)", label: summary.exerciseCount == 1 ? "Exercise" : "Exercises", icon: "list.bullet.clipboard.fill")
                }

                if let goalMet = summary.goalMet {
                    goalMetCard(goalMet)
                }

                if hasRecords {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("Personal Records")
                            .font(.headline)

                        ForEach(summary.personalRecords) { record in
                            HStack {
                                Image(systemName: "trophy.fill")
                                    .foregroundStyle(Color.accentColor)
                                    .accessibilityHidden(true)
                                Text(record.exerciseName)
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Text("\(TempusFormat.weight(record.weight))kg × \(record.reps)")
                                    .font(.metric(.subheadline, weight: .semibold))
                                    .foregroundStyle(.accent)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .tempusCard()
                }
            }
            .padding(.horizontal, Spacing.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.appBackground)
        .safeAreaBar(edge: .bottom) {
            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .padding(.horizontal, Spacing.lg)
            .padding(.bottom, Spacing.xs)
        }
        .onAppear { appeared = true }
    }

    /// This workout hit the weekly goal: the moment to celebrate, since the home screen is hidden
    private func goalMetCard(_ goalMet: WorkoutSummary.GoalMet) -> some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "flame.fill")
                .font(.largeTitle)
                .foregroundStyle(.orange)
                .symbolEffect(.bounce, value: appeared)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("Weekly Goal Met")
                    .font(.headline)
                Text("\(goalMet.workouts) of \(goalMet.goal) workouts\(goalMet.streak > 1 ? " · \(goalMet.streak)-week streak" : "")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tempusCard()
        .accessibilityElement(children: .combine)
    }

    private func statTile(value: String, label: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            Text(value)
                .font(.metric(.title))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tempusCard()
        .accessibilityElement(children: .combine)
    }

    /// "42 min" or "1 h 05 min"
    static func durationString(_ duration: TimeInterval) -> String {
        let minutes = max(1, Int(duration / 60))
        return minutes >= 60 ? String(format: "%d h %02d min", minutes / 60, minutes % 60) : "\(minutes) min"
    }
}
