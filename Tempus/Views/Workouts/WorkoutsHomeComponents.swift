//
//  WorkoutsHomeComponents.swift
//  Tempus
//
//  Building blocks for the Workouts tab: week header, hero goal card, compact
//  workout cards and the empty-week state.
//

import SwiftData
import SwiftUI

// MARK: - Week header

/// "This Week" / "Last Week" / "12–18 Oct" with chevrons. Swiping the header or the
/// hero card also changes week.
struct WeekHeader: View {
    let weekStart: Date
    let weekOffset: Int
    let onChange: (Int) -> Void

    private static let dayMonth: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d MMM"
        return formatter
    }()

    private static let day: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d"
        return formatter
    }()

    /// "12–18 Oct", or "28 Sep – 4 Oct" across months
    static func rangeText(for weekStart: Date) -> String {
        let calendar = Calendar.current
        let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart) ?? weekStart
        if calendar.isDate(weekStart, equalTo: weekEnd, toGranularity: .month) {
            return "\(day.string(from: weekStart))–\(dayMonth.string(from: weekEnd))"
        }
        return "\(dayMonth.string(from: weekStart)) – \(dayMonth.string(from: weekEnd))"
    }

    private var title: String {
        switch weekOffset {
        case 0: "This Week"
        case -1: "Last Week"
        default: Self.rangeText(for: weekStart)
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            chevron("chevron.left", label: "Previous week", enabled: true) { onChange(weekOffset - 1) }

            Spacer(minLength: Spacing.xs)

            // Tapping the title returns to this week
            Button {
                guard weekOffset != 0 else { return }
                HapticManager.shared.trigger(.light)
                onChange(0)
            } label: {
                VStack(spacing: 0) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    if weekOffset >= -1 {
                        Text(Self.rangeText(for: weekStart))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .contentTransition(.numericText(value: Double(weekOffset)))
            }
            .buttonStyle(.plain)
            .accessibilityHint(weekOffset != 0 ? "Returns to this week" : "")

            Spacer(minLength: Spacing.xs)

            chevron("chevron.right", label: "Next week", enabled: weekOffset < 0) { onChange(weekOffset + 1) }
        }
    }

    private func chevron(_ symbol: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            HapticManager.shared.trigger(.light)
            action()
        } label: {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(enabled ? Color.accentColor : Color.secondary.opacity(0.3))
                .frame(width: 44, height: 44)
                .background(Color.cardBackground, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}

// MARK: - Hero card

/// Large weekly goal ring alongside the week's volume, sets and exercises
struct WeekHeroCard: View {
    let workoutCount: Int
    let weeklyGoal: Int
    let volume: Double
    let volumeChange: Double?
    let setCount: Int
    let exerciseCount: Int

    @State private var animatedProgress: Double = 0
    /// Bumped when the goal is reached; drives the ring's keyframe pop and the ✓ bounce
    @State private var celebrationCount = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fillAnimation: Animation {
        reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.6, dampingFraction: 0.75)
    }

    private var progress: Double {
        guard weeklyGoal > 0 else { return 0 }
        return min(Double(workoutCount) / Double(weeklyGoal), 1)
    }

    private var goalMet: Bool { workoutCount >= weeklyGoal && weeklyGoal > 0 }

    var body: some View {
        HStack(spacing: Spacing.lg) {
            ring
            VStack(alignment: .leading, spacing: Spacing.sm) {
                metric(
                    value: "\(TempusFormat.volume(volume)) kg",
                    label: "Volume",
                    icon: "dumbbell.fill",
                    change: volumeChange
                )
                metric(value: "\(setCount)", label: setCount == 1 ? "Set" : "Sets", icon: "square.stack.3d.up.fill")
                metric(value: "\(exerciseCount)", label: exerciseCount == 1 ? "Exercise" : "Exercises", icon: "list.bullet.clipboard.fill")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .tempusCard(padding: Spacing.lg)
        // Numbers count to their new values when a workout is saved or deleted
        .animation(reduceMotion ? nil : .snappy, value: volume)
        .animation(reduceMotion ? nil : .snappy, value: setCount)
        .animation(reduceMotion ? nil : .snappy, value: exerciseCount)
        .onAppear {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.8, dampingFraction: 0.8)) { animatedProgress = progress }
        }
        .onChange(of: progress) { _, newValue in
            withAnimation(fillAnimation) { animatedProgress = newValue }
        }
        // The goal is usually reached behind the logger and its summary, so the pop waits
        // until the card is visible again
        .onChange(of: ActiveWorkoutStore.shared.celebrateGoalOnReturn) { _, shouldCelebrate in
            guard shouldCelebrate else { return }
            ActiveWorkoutStore.shared.celebrateGoalOnReturn = false
            if goalMet { celebrate() }
        }
    }

    private var ring: some View {
        ZStack {
            Circle()
                .stroke(Color.insetBackground, lineWidth: 12)

            Circle()
                .trim(from: 0, to: animatedProgress)
                .stroke(
                    goalMet ? Color.positive : Color.accentColor,
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))

            VStack(spacing: 0) {
                if goalMet {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(.positive)
                        .symbolEffect(.bounce, value: celebrationCount)
                        .transition(.scale.combined(with: .opacity))
                }
                Text("\(workoutCount)/\(weeklyGoal)")
                    .font(.metric(.title2))
                    .contentTransition(.numericText(value: Double(workoutCount)))
                Text("workouts")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

        }
        // Goal reached: the ring pops and glows green once
        .keyframeAnimator(initialValue: RingCelebration(), trigger: celebrationCount) { content, frame in
            content
                .scaleEffect(frame.scale)
                .shadow(color: Color.positive.opacity(frame.glow), radius: 14)
        } keyframes: { _ in
            KeyframeTrack(\.scale) {
                // Hold briefly while the logger finishes sliding away
                LinearKeyframe(1, duration: 0.45)
                SpringKeyframe(1.1, duration: 0.22, spring: .snappy)
                SpringKeyframe(0.97, duration: 0.18)
                SpringKeyframe(1, duration: 0.35, spring: .bouncy)
            }
            KeyframeTrack(\.glow) {
                LinearKeyframe(0, duration: 0.45)
                LinearKeyframe(0.7, duration: 0.2)
                LinearKeyframe(0, duration: 0.7)
            }
        }
        .frame(width: 112, height: 112)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(workoutCount) of \(weeklyGoal) workouts\(goalMet ? ", goal met" : "")")
    }

    private func metric(value: String, label: String, icon: String, change: Double? = nil) -> some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(Color.accentColor)
                .frame(width: 22)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text(value)
                        .font(.metric(.headline))
                        .contentTransition(.numericText())
                    if let change, abs(change) >= 1 {
                        Text(TempusFormat.volumeChange(change))
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(change > 0 ? Color.positive : Color.secondary)
                            .accessibilityLabel("\(change > 0 ? "up" : "down") \(TempusFormat.volume(abs(change))) kilograms on last week")
                    }
                }
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func celebrate() {
        // The summary already gave the success haptic; this is the visual payoff
        guard !reduceMotion else { return }
        celebrationCount += 1
    }
}

/// Animated values for the goal-reached ring pop
private struct RingCelebration {
    var scale: Double = 1
    var glow: Double = 0
}

// MARK: - Workout card

/// Compact card for one workout: routine tile, name, exercises · sets · volume, and date.
/// Also used by the calendar's week list.
struct WorkoutCardView: View {
    let workout: WorkoutEntry
    /// Shows a trophy when this workout set a personal record
    var hasPersonalRecord: Bool = false

    private static let calendar = Calendar.current
    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEE d MMM"
        return formatter
    }()

    /// Older workouts were named "Push Day - 16 Oct 2026"; the date is shown separately
    static func displayName(_ name: String) -> String {
        let pattern = #"\s+-\s+\d{1,2}\s+\w{3,9}\s+\d{4}$"#
        let trimmed = name.replacingOccurrences(of: pattern, with: "", options: .regularExpression)
        return trimmed.isEmpty ? name : trimmed
    }

    /// "5 exercises · 15 sets · 3.5k kg": short enough to always fit on one line
    static func breakdown(_ workout: WorkoutEntry) -> String {
        // Routine exercises left empty don't count
        let exercises = workout.exercisesData.filter { $0.sets.contains(where: \.hasData) }.count
        let sets = workout.exercisesData.reduce(0) { $0 + $1.sets.filter(\.hasData).count }
        var parts = ["\(exercises) exercise\(exercises == 1 ? "" : "s")"]
        if sets > 0 { parts.append("\(sets) set\(sets == 1 ? "" : "s")") }
        if workout.totalVolume > 0 { parts.append("\(TempusFormat.volume(workout.totalVolume)) kg") }
        return parts.joined(separator: " · ")
    }

    private var dateText: String {
        if Self.calendar.isDateInToday(workout.workoutDate) { return "Today" }
        if Self.calendar.isDateInYesterday(workout.workoutDate) { return "Yesterday" }
        return Self.dayFormatter.string(from: workout.workoutDate)
    }

    /// "Fri 16 Oct · 52 min" when the workout was timed
    private var dateLine: String {
        guard let seconds = WorkoutDurationStore.duration(for: workout.id), seconds >= 60 else { return dateText }
        return "\(dateText) · \(WorkoutSummaryView.durationString(seconds))"
    }

    var body: some View {
        // A swipe-deleted workout is still drawn for a frame while its row animates out;
        // reading a deleted model's properties traps, so draw nothing
        if workout.isDeleted || workout.modelContext == nil {
            Color.clear.frame(height: 0)
        } else {
            card
        }
    }

    private var card: some View {
        HStack(spacing: Spacing.sm) {
            tile

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(Self.displayName(workout.workoutName))
                        .font(.headline)
                        .lineLimit(1)
                    if hasPersonalRecord {
                        Image(systemName: "trophy.fill")
                            .font(.caption)
                            .foregroundStyle(Color.accentColor)
                            .accessibilityLabel("Personal record")
                    }
                }

                Text(Self.breakdown(workout))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(dateLine)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tempusCard(padding: 14)
        .accessibilityElement(children: .combine)
    }

    private var tile: some View {
        RoutineTile(emoji: workout.routine?.emoji, size: 48)
    }
}

/// Accent-tinted square with the routine's icon (or a generic lifter)
struct RoutineTile: View {
    let emoji: String?
    var size: CGFloat = 48

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size >= 48 ? Radius.inner : Radius.small, style: .continuous)
                .fill(Color.accentColor.opacity(0.12))
            if let emoji, !emoji.isEmpty {
                Text(emoji)
                    .font(size >= 48 ? .title2 : .title3)
            } else {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(size >= 48 ? .title3 : .headline)
                    .foregroundStyle(Color.accentColor)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Cards that scale down slightly while pressed
struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Start card

/// A routine offered for starting, with when it was last done
struct RoutineStartOption: Identifiable {
    let routine: WorkoutRoutine
    let lastDone: Date?
    var id: UUID { routine.id }
}

/// This week with nothing logged: one-tap starts (recent routines, or Empty Workout), or Resume.
/// This week with workouts: a single Start Workout menu (or Resume) to keep the page clean.
/// Past weeks with nothing logged: a rest-week message.
struct WeekStartCard: View {
    let isCurrentWeek: Bool
    /// Workouts already logged in the displayed week
    let hasWorkouts: Bool
    /// Routines to start from, in display order (empty week card)
    let routineOptions: [RoutineStartOption]
    /// Every startable routine, for the Start Workout menu once the week has workouts
    let menuRoutines: [WorkoutRoutine]
    /// Name of the workout in progress, if any
    let inProgressName: String?
    let onStartWorkout: () -> Void
    let onStartRoutine: (WorkoutRoutine) -> Void
    let onResume: () -> Void

    private var showsRows: Bool { isCurrentWeek && (inProgressName != nil || !routineOptions.isEmpty) }

    var body: some View {
        if isCurrentWeek && hasWorkouts {
            compactStart
        } else {
            card
        }
    }

    /// Once the week has workouts, a single button keeps the page clean:
    /// Start Workout opens a menu (Empty Workout, then routines); Resume while one is in progress
    @ViewBuilder
    private var compactStart: some View {
        if let inProgressName {
            Button(action: onResume) {
                Label("Resume \(inProgressName)", systemImage: "arrow.uturn.forward")
                    .labelStyle(.titleAndIcon)
                    .font(.headline)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
        } else {
            Menu {
                Button(action: onStartWorkout) {
                    Label("Empty Workout", systemImage: "plus")
                }

                if !menuRoutines.isEmpty {
                    Section("Routines") {
                        ForEach(menuRoutines) { routine in
                            Button {
                                onStartRoutine(routine)
                            } label: {
                                Text(routine.name)
                            }
                        }
                    }
                }
            } label: {
                Label("Start Workout", systemImage: "plus")
                    .labelStyle(.titleAndIcon)
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .menuStyle(.button)
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
        }
    }

    private var card: some View {
        VStack(spacing: Spacing.sm) {
            header

            if isCurrentWeek {
                if let inProgressName {
                    Button(action: onResume) {
                        StartRowLabel(
                            emoji: nil,
                            title: "Resume \(inProgressName)",
                            subtitle: "In progress",
                            systemImage: "arrow.uturn.forward"
                        )
                    }
                    .buttonStyle(PressableCardStyle())
                } else if !routineOptions.isEmpty {
                    VStack(spacing: Spacing.xs) {
                        ForEach(routineOptions) { option in
                            Button {
                                onStartRoutine(option.routine)
                            } label: {
                                StartRowLabel(
                                    emoji: option.routine.emoji,
                                    title: option.routine.name,
                                    subtitle: Self.lastDoneText(option.lastDone),
                                    systemImage: "play.fill"
                                )
                            }
                            .buttonStyle(PressableCardStyle())
                            .accessibilityLabel("Start \(option.routine.name)")
                        }
                    }

                    splitStart
                } else if !menuRoutines.isEmpty {
                    splitStart
                } else {
                    Button(action: onStartWorkout) {
                        Label("Start Workout", systemImage: "plus")
                            .labelStyle(.titleAndIcon)
                            .font(.headline)
                            .padding(.horizontal, Spacing.sm)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .padding(.top, Spacing.xxs)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, showsRows ? Spacing.md : Spacing.lg)
        .tempusCard()
    }

    /// Start from empty, or pick any routine, side by side
    private var splitStart: some View {
        HStack(spacing: Spacing.xs) {
            Button(action: onStartWorkout) {
                splitLabel("Empty", systemImage: "plus")
            }
            .accessibilityLabel("Start an empty workout")

            Menu {
                ForEach(menuRoutines) { routine in
                    Button(routine.name) { onStartRoutine(routine) }
                }
            } label: {
                splitLabel("Routine", systemImage: "list.bullet")
            }
            .menuStyle(.button)
            .accessibilityLabel("Start from a routine")
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
    }

    private func splitLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .labelStyle(.titleAndIcon)
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .frame(maxWidth: .infinity, minHeight: 32)
    }

    @ViewBuilder
    private var header: some View {
        // The routines carry the card; the glyph would only push them down
        if !showsRows {
            Image(systemName: isCurrentWeek ? "figure.strengthtraining.traditional" : "moon.zzz.fill")
                .font(.largeTitle)
                .foregroundStyle(isCurrentWeek ? Color.accentColor : Color.secondary)
                .accessibilityHidden(true)
        }

        VStack(spacing: Spacing.xxs) {
            Text(isCurrentWeek ? "No workouts yet this week" : "Rest week")
                .font(.headline)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var subtitle: String {
        if !isCurrentWeek { return "No workouts were logged this week." }
        if inProgressName != nil { return "Pick up where you left off." }
        return routineOptions.isEmpty ? "Start one now." : "Pick up where you left off."
    }

    static func lastDoneText(_ date: Date?) -> String {
        guard let date else { return "Not done yet" }
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Last done today" }
        if calendar.isDateInYesterday(date) { return "Last done yesterday" }
        return "Last done " + date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(Locale(identifier: "en_GB")))
    }
}

/// Row inside the start card: icon tile, title, subtitle and a round accent action
private struct StartRowLabel: View {
    let emoji: String?
    let title: String
    let subtitle: String
    let systemImage: String

    var body: some View {
        HStack(spacing: Spacing.sm) {
            RoutineTile(emoji: emoji, size: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            Image(systemName: systemImage)
                .font(.footnote.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(Color.accentColor, in: Circle())
                .accessibilityHidden(true)
        }
        .padding(Spacing.xs)
        .padding(.trailing, Spacing.xxs)
        .background(Color.insetBackground, in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Deload badge

/// Toolbar badge beside the streak, shown while this week is a deload or one is due.
/// Tap for what a deload means and to switch this week's deload on or off.
struct DeloadBadge: View {
    enum Status: Equatable {
        case active
        case due(weeksWithoutDeload: Int)
    }

    let status: Status
    let weightPercent: Int
    let onSetDeload: (Bool) -> Void

    @State private var showingInfo = false

    private var isActive: Bool { status == .active }

    var body: some View {
        Button {
            HapticManager.shared.trigger(.light)
            showingInfo = true
        } label: {
            Image(systemName: isActive ? "arrow.down.right.circle.fill" : "arrow.down.right.circle")
                .foregroundStyle(.recovery)
                .symbolEffect(.pulse, options: .repeat(.periodic(delay: 3)), isActive: !isActive)
        }
        .accessibilityLabel(isActive ? "Deload week" : "Deload due")
        .popover(isPresented: $showingInfo, arrowEdge: .top) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(title)
                        .font(.headline)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Toggle("Deload This Week", isOn: Binding(
                    get: { isActive },
                    set: { newValue in
                        HapticManager.shared.trigger(newValue ? .success : .light)
                        onSetDeload(newValue)
                    }
                ))
                .font(.subheadline.weight(.semibold))
                .tint(.recovery)
            }
            .padding()
            .frame(width: 280)
            .presentationCompactAdaptation(.popover)
        }
    }

    private var title: String {
        switch status {
        case .active: "Deload Week"
        case .due(let weeks): "\(weeks) Weeks Without a Deload"
        }
    }

    private var message: String {
        switch status {
        case .active:
            "~\(weightPercent)% weight and about half the sets. Stop well short of failure. Suggestions in the logger are scaled down."
        case .due:
            "A lighter week helps clear built-up fatigue. Turn it on to scale this week's suggestions to ~\(weightPercent)% weight and about half the sets."
        }
    }
}

/// Logger toolbar icon during a deload week; tap for the guidance
struct DeloadInfoButton: View {
    let weightPercent: Int
    @State private var showingInfo = false

    var body: some View {
        Button {
            HapticManager.shared.trigger(.light)
            showingInfo = true
        } label: {
            Image(systemName: "arrow.down.right.circle.fill")
                .foregroundStyle(.recovery)
        }
        .accessibilityLabel("Deload week")
        .accessibilityHint("Shows deload guidance")
        .popover(isPresented: $showingInfo, arrowEdge: .top) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Deload Week")
                    .font(.headline)
                Text("~\(weightPercent)% weight and about half the sets. Stop well short of failure. Suggested values are already scaled down.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding()
            .frame(width: 280)
            .presentationCompactAdaptation(.popover)
        }
    }
}
