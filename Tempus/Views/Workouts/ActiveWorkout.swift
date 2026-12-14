//
//  ActiveWorkout.swift
//  Tempus
//
//  The workout in progress: an observable wrapper around `WorkoutDraft`, the mini bar
//  shown above the tab bar while one exists, and the prompt shown when starting another.
//

import ActivityKit
import SwiftUI

// MARK: - Store

/// Single source of truth for the in-progress workout. The draft is persisted in
/// UserDefaults (so it survives the app being closed) and mirrored here so the tab bar
/// accessory updates as soon as a workout is minimised, saved or discarded.
@MainActor
@Observable
final class ActiveWorkoutStore {
    static let shared = ActiveWorkoutStore()

    /// The minimised or unfinished workout, if any
    private(set) var draft: WorkoutDraft?

    /// Presents the logger for `draft` (from the tab bar accessory or the in-progress prompt)
    var isShowingLogger = false

    /// A logger is on screen (set by the logger itself), so there's nothing to resume into
    var isLoggerOpen = false

    /// Set when a finished workout completed this week's goal; the Workouts ring pops once
    /// it's visible again (after the summary closes), then clears it
    var celebrateGoalOnReturn = false

    private init() {
        if let saved = WorkoutDraft.load(), !saved.exercises.isEmpty {
            draft = saved
        }
        // Bring the Live Activity in line with what's actually in progress
        if let draft, let startedAt = draft.startedAt, Calendar.current.isDateInToday(draft.date) {
            WorkoutActivityController.shared.startOrUpdate(state: draft.activityState, startedAt: startedAt)
        } else {
            WorkoutActivityController.shared.endAll()
        }
    }

    /// Keeps the workout for later. Workouts with no exercises aren't worth keeping.
    func save(_ draft: WorkoutDraft) {
        guard !draft.exercises.isEmpty else {
            clear()
            return
        }
        WorkoutDraft.save(draft)
        self.draft = draft
    }

    /// Forgets the in-progress workout (after it's saved or discarded)
    func clear() {
        WorkoutDraft.clear()
        draft = nil
        WorkoutActivityController.shared.endAll()
    }

    func resume() {
        guard draft != nil, !isLoggerOpen else { return }
        isShowingLogger = true
    }
}

extension WorkoutDraft {
    /// Sets with a weight or reps entered
    var loggedSetCount: Int {
        exercises.reduce(0) { $0 + $1.sets.filter(\.hasData).count }
    }

    var activityState: WorkoutActivityAttributes.ContentState {
        .init(workoutName: name, loggedSets: loggedSetCount, exerciseCount: exercises.count)
    }
}

// MARK: - Live Activity

/// Starts, updates and ends the Lock Screen / Dynamic Island Live Activity for the
/// workout in progress. Only one runs at a time.
@MainActor
final class WorkoutActivityController {
    static let shared = WorkoutActivityController()

    private var lastState: WorkoutActivityAttributes.ContentState?

    private init() {}

    private var current: Activity<WorkoutActivityAttributes>? {
        Activity<WorkoutActivityAttributes>.activities.first
    }

    /// Starts an activity for this workout, or updates the one already running
    func startOrUpdate(state: WorkoutActivityAttributes.ContentState, startedAt: Date) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let content = ActivityContent(state: state, staleDate: nil)

        if let activity = current, activity.attributes.startedAt == startedAt {
            guard state != lastState else { return }
            lastState = state
            Task { await activity.update(content) }
            return
        }

        // A different workout (or none): replace whatever is running
        endAll()
        do {
            _ = try Activity.request(attributes: WorkoutActivityAttributes(startedAt: startedAt), content: content)
            lastState = state
        } catch {
            print("DEBUG: Live Activity request failed: \(error)")
        }
    }

    func endAll() {
        lastState = nil
        for activity in Activity<WorkoutActivityAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}

// MARK: - Tab bar accessory

/// Mini bar above the tab bar while a workout is in progress. Tap to return to it;
/// long-press to discard.
struct ActiveWorkoutAccessory: View {
    let draft: WorkoutDraft
    let onOpen: () -> Void
    let onDiscard: () -> Void

    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    /// The timer only means something for a workout being logged today
    private var startedToday: Date? {
        guard let startedAt = draft.startedAt, Calendar.current.isDateInToday(draft.date) else { return nil }
        return startedAt
    }

    private var detail: String {
        let sets = draft.loggedSetCount
        let exercises = draft.exercises.count
        return "\(sets) set\(sets == 1 ? "" : "s") · \(exercises) exercise\(exercises == 1 ? "" : "s")"
    }

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Spacing.sm) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.headline)
                    .foregroundStyle(Color.accentColor)
                    .symbolEffect(.pulse, options: .repeat(.periodic(delay: 2)))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 0) {
                    Text(draft.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)

                    if placement != .inline {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: Spacing.xs)

                if let startedAt = startedToday {
                    TimelineView(.periodic(from: startedAt, by: 1)) { context in
                        Text(LoggingBottomBar.elapsedString(from: startedAt, to: context.date))
                            .font(.metric(.subheadline, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Workout in progress: \(draft.name), \(detail)")
        .accessibilityHint("Opens the workout")
        .contextMenu {
            Button(action: onOpen) {
                Label("Resume Workout", systemImage: "play.fill")
            }
            Button(role: .destructive, action: onDiscard) {
                Label("Discard Workout", systemImage: "trash")
            }
        }
    }
}

extension View {
    /// `tabViewBottomAccessory(isEnabled:)` needs iOS 26.1; on 26.0 the accessory is
    /// added only while enabled.
    @ViewBuilder
    func activeWorkoutAccessory<Content: View>(isEnabled: Bool, @ViewBuilder content: () -> Content) -> some View {
        if #available(iOS 26.1, *) {
            tabViewBottomAccessory(isEnabled: isEnabled, content: content)
        } else if isEnabled {
            tabViewBottomAccessory(content: content)
        } else {
            self
        }
    }
}

// MARK: - Starting another workout

/// A workout someone tried to start while another was in progress
struct PendingWorkoutStart: Identifiable {
    let id = UUID()
    let start: () -> Void
}

extension View {
    /// Asks whether to resume the in-progress workout or discard it before starting a new one.
    /// `allowsResume` is false inside sheets, where the logger can't be presented over them;
    /// the workout can be resumed from the bar above the tab bar instead.
    func activeWorkoutConflictAlert(pending: Binding<PendingWorkoutStart?>, allowsResume: Bool = true) -> some View {
        let store = ActiveWorkoutStore.shared
        return alert(
            "Workout in Progress",
            isPresented: Binding(
                get: { pending.wrappedValue != nil },
                set: { if !$0 { pending.wrappedValue = nil } }
            ),
            presenting: pending.wrappedValue
        ) { pendingStart in
            if allowsResume {
                Button("Resume \(store.draft?.name ?? "Workout")") {
                    store.resume()
                }
            }
            Button("Discard and Start New", role: .destructive) {
                store.clear()
                pendingStart.start()
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text(allowsResume
                 ? "\(store.draft?.name ?? "A workout") hasn't been finished. Resume it, or discard it to start a new one."
                 : "\(store.draft?.name ?? "A workout") hasn't been finished. Discard it to start a new one, or resume it from the bar above the tabs.")
        }
    }
}
