//
//  WorkoutsListView.swift
//  Tempus
//
//  REBUILT from scratch with working week navigation pattern
//

import SwiftUI
import SwiftData

struct WorkoutsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutEntry.workoutDate, order: .reverse) private var workouts: [WorkoutEntry]
    @Query(sort: \WorkoutRoutine.name) private var allRoutines: [WorkoutRoutine]
    @AppStorage(RoutineArchive.key) private var archivedRoutinesRaw: String = ""

    /// Archived routines can't be started
    private var routines: [WorkoutRoutine] { RoutineArchive.active(allRoutines, raw: archivedRoutinesRaw) }

    @Binding var showWorkoutLoggerFromOnboarding: Bool
    @State private var showingWorkoutLogging = false
    @State private var selectedWorkout: WorkoutEntry?
    @State private var routineToStart: WorkoutRoutine?
    @State private var showingCalendar = false
    @State private var showingSettings = false
    @AppStorage(DeloadKey.weeks) private var deloadWeeksRaw: String = ""
    @AppStorage(DeloadKey.weightPercent) private var deloadWeightPercent: Int = DeloadService.defaultWeightPercent
    @State private var pendingStart: PendingWorkoutStart?
    @State private var saveErrorMessage: String?
    @AppStorage("userName") private var userName: String = ""
    @AppStorage(SharedDefaultsKey.weeklyWorkoutGoal, store: .shared) private var weeklyWorkoutGoal: Int = 3
    @State private var currentGreeting: String = "Workouts"

    // Week navigation state
    @State private var weekOffset: Int = 0  // 0 = current week, -1 = last week, +1 = next week
    /// Edge the new week slides in from
    @State private var weekInsertionEdge: Edge = .leading
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Weeks slide in from the side they come from; with Reduce Motion they cross-fade
    private var weekTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .move(edge: weekInsertionEdge).combined(with: .opacity),
            removal: .move(edge: weekInsertionEdge == .leading ? .trailing : .leading).combined(with: .opacity)
        )
    }
    @Namespace private var cardTransition

    // Computed week boundaries
    private var currentWeekStart: Date {
        let calendar = Calendar.current
        let now = Date()
        guard let thisWeekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) else {
            return now
        }
        guard let offsetWeek = calendar.date(byAdding: .weekOfYear, value: weekOffset, to: thisWeekStart) else {
            return thisWeekStart
        }
        return offsetWeek
    }

    private var currentWeekEnd: Date {
        Calendar.current.date(byAdding: .day, value: 7, to: currentWeekStart)!
    }

    /// The calendar week we're in (not the one on screen) has reached the goal
    private var goalMetThisWeek: Bool {
        let thisWeek = Calendar.current.startOfWeek(for: Date())
        let count = workouts.filter { Calendar.current.startOfWeek(for: $0.workoutDate) == thisWeek }.count
        return weeklyWorkoutGoal > 0 && count >= weeklyWorkoutGoal
    }

    // Filtered workouts for displayed week
    private var workoutsThisWeek: [WorkoutEntry] {
        workouts.filter { $0.workoutDate >= currentWeekStart && $0.workoutDate < currentWeekEnd }
    }

    /// This week's deload state for the toolbar badge: active, due, or neither (badge hidden)
    private var deloadStatus: DeloadBadge.Status? {
        if DeloadService.isDeloadWeek(Date(), raw: deloadWeeksRaw) { return .active }
        let firstWorkoutDate = workouts.last?.workoutDate
        guard DeloadService.shouldSuggestDeload(raw: deloadWeeksRaw, firstWorkoutDate: firstWorkoutDate),
              let weeks = DeloadService.weeksWithoutDeload(raw: deloadWeeksRaw, firstWorkoutDate: firstWorkoutDate) else {
            return nil
        }
        return .due(weeksWithoutDeload: weeks)
    }

    // Current streak (uses all workouts, not just displayed week)
    private var currentStreak: Int {
        AnalyticsService.currentStreak(workouts: workouts, weeklyGoal: weeklyWorkoutGoal)
    }

    var body: some View {
        NavigationStack {
            Group {
                if workouts.isEmpty {
                    ContentUnavailableView {
                        Label("No Workouts Yet", systemImage: "figure.strengthtraining.traditional")
                    } description: {
                        Text("Log your first workout to start tracking your progress")
                    } actions: {
                        Button {
                            startWorkout { showingWorkoutLogging = true }
                        } label: {
                            Label("Start Workout", systemImage: "plus")
                                .labelStyle(.titleAndIcon)
                                .font(.headline)
                                .padding(.horizontal, Spacing.sm)
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                    }
                } else {
                    WorkoutsListContent(
                        allWorkouts: workouts,
                        weekOffset: weekOffset,
                        weeklyGoal: weeklyWorkoutGoal,
                        cardTransition: cardTransition,
                        onWeekOffsetChange: changeWeek,
                        onDeleteWorkout: deleteWorkout,
                        onSelectWorkout: { workout in
                            selectedWorkout = workout
                        },
                        routines: routines,
                        onStartWorkout: {
                            startWorkout { showingWorkoutLogging = true }
                        },
                        onStartRoutine: { routine in
                            startWorkout { routineToStart = routine }
                        }
                    )
                    .id(weekOffset)
                    .transition(weekTransition)
                }
            }
            .background(Color.appBackground)
            .navigationTitle(currentGreeting)
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                updateGreeting()
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .accessibilityLabel("Settings")
                    }
                }

                // Status: deload (only when active or due) and streak
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if let deloadStatus {
                        DeloadBadge(status: deloadStatus, weightPercent: deloadWeightPercent) { isDeload in
                            withAnimation(.snappy) {
                                deloadWeeksRaw = DeloadService.settingDeload(isDeload, forWeekOf: Date(), raw: deloadWeeksRaw)
                            }
                        }
                    }
                    StreakBadge(currentStreak: currentStreak, weeklyGoal: weeklyWorkoutGoal, goalMetThisWeek: goalMetThisWeek)
                }

                ToolbarSpacer(.fixed, placement: .topBarTrailing)

                // Calendar (also where to log a workout for another day)
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCalendar = true
                    } label: {
                        Image(systemName: "calendar")
                            .accessibilityLabel("Workout calendar")
                    }

                }
            }
            .fullScreenCover(isPresented: $showingWorkoutLogging) {
                WorkoutLoggingView()
            }
            .fullScreenCover(item: $selectedWorkout) { workout in
                WorkoutEditView(workout: workout)
                    .navigationTransition(.zoom(sourceID: workout.id, in: cardTransition))
            }
            .fullScreenCover(item: $routineToStart) { routine in
                WorkoutLoggingView(routine: routine)
            }
            .activeWorkoutConflictAlert(pending: $pendingStart)
            .saveErrorAlert(message: $saveErrorMessage)
            .sheet(isPresented: $showingCalendar) {
                WorkoutCalendarView()
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .onChange(of: showWorkoutLoggerFromOnboarding, initial: true) { _, newValue in
                if newValue {
                    showingWorkoutLogging = true
                    showWorkoutLoggerFromOnboarding = false
                }
            }
        }
    }

    /// Moves to another week, sliding the new one in from the matching side
    private func changeWeek(to newOffset: Int) {
        guard newOffset <= 0, newOffset != weekOffset else { return }
        weekInsertionEdge = newOffset < weekOffset ? .leading : .trailing
        withAnimation(.snappy(duration: 0.35)) {
            weekOffset = newOffset
        }
    }

    /// Starts a workout, or asks what to do with the one already in progress
    private func startWorkout(_ start: @escaping () -> Void) {
        if ActiveWorkoutStore.shared.draft != nil {
            pendingStart = PendingWorkoutStart(start: start)
        } else {
            start()
        }
    }

    private func deleteWorkout(_ workout: WorkoutEntry) {
        HapticManager.shared.trigger(.warning)
        let workoutID = workout.id
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            modelContext.delete(workout)
        }

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            saveErrorMessage = error.localizedDescription
            return
        }
        WorkoutDurationStore.setDuration(nil, for: workoutID)

        WidgetRefresher.reloadAll()
    }

    private func updateGreeting() {
        guard !userName.isEmpty else {
            currentGreeting = "Workouts"
            return
        }

        let hour = Calendar.current.component(.hour, from: Date())
        let messages: [String] = switch hour {
        case 5..<12:
            ["Morning \(userName)", "Let's go \(userName)", "Ready \(userName)?", "Time to train \(userName)"]
        case 12..<17:
            ["Hey \(userName)", "Let's work \(userName)", "Ready \(userName)?", "Time to move \(userName)"]
        case 17..<22:
            ["Evening \(userName)", "Let's go \(userName)", "Ready \(userName)?", "Time to push \(userName)"]
        default:
            ["Hey \(userName)", "Can't sleep \(userName)?", "Night owl \(userName)?", "Late session \(userName)?"]
        }

        currentGreeting = messages.randomElement() ?? messages[0]
    }
}

// MARK: - Content View (receives all workouts and filters internally)
struct WorkoutsListContent: View {
    let allWorkouts: [WorkoutEntry]
    let weekOffset: Int
    let weeklyGoal: Int
    /// Source for the zoom transition into a workout
    let cardTransition: Namespace.ID
    let onWeekOffsetChange: (Int) -> Void
    let onDeleteWorkout: (WorkoutEntry) -> Void
    let onSelectWorkout: (WorkoutEntry) -> Void
    let routines: [WorkoutRoutine]
    let onStartWorkout: () -> Void
    let onStartRoutine: (WorkoutRoutine) -> Void

    private let calendar = Calendar.current
    private let activeWorkout = ActiveWorkoutStore.shared

    /// Routines for the start card: the three most recently done, oldest of those first
    private var routineOptions: [RoutineStartOption] {
        var lastDone: [UUID: Date] = [:]
        for workout in allWorkouts {
            guard let id = workout.routine?.id else { continue }
            if lastDone[id].map({ workout.workoutDate > $0 }) ?? true {
                lastDone[id] = workout.workoutDate
            }
        }
        let recent = routines
            .compactMap { routine in lastDone[routine.id].map { RoutineStartOption(routine: routine, lastDone: $0) } }
            .sorted { ($0.lastDone ?? .distantPast) > ($1.lastDone ?? .distantPast) }
            .prefix(3)
        return recent.reversed()
    }

    // Computed week boundaries based on weekOffset
    private var currentWeekStart: Date {
        let now = Date()
        guard let thisWeekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) else {
            return now
        }
        guard let offsetWeek = calendar.date(byAdding: .weekOfYear, value: weekOffset, to: thisWeekStart) else {
            return thisWeekStart
        }
        return offsetWeek
    }

    private var currentWeekEnd: Date {
        calendar.date(byAdding: .day, value: 7, to: currentWeekStart)!
    }

    // Filter workouts for displayed week
    private var workoutsThisWeek: [WorkoutEntry] {
        allWorkouts.filter { $0.workoutDate >= currentWeekStart && $0.workoutDate < currentWeekEnd }
    }

    // Previous week boundaries
    private var previousWeekStart: Date {
        calendar.date(byAdding: .weekOfYear, value: -1, to: currentWeekStart) ?? currentWeekStart
    }

    private var previousWeekEnd: Date {
        currentWeekStart
    }

    // Filter workouts for previous week
    private var workoutsLastWeek: [WorkoutEntry] {
        allWorkouts.filter { $0.workoutDate >= previousWeekStart && $0.workoutDate < previousWeekEnd }
    }

    // Stats computed from filtered workouts
    private var workoutCount: Int {
        workoutsThisWeek.count
    }

    /// Exercises with at least one logged set (routine exercises left empty don't count)
    private var exerciseCount: Int {
        workoutsThisWeek.reduce(0) { total, workout in
            total + workout.exercisesData.filter { $0.sets.contains(where: \.hasData) }.count
        }
    }

    private var totalWeight: Double {
        workoutsThisWeek.reduce(0.0) { $0 + $1.totalVolume }
    }

    private var totalWeightLastWeek: Double {
        workoutsLastWeek.reduce(0.0) { $0 + $1.totalVolume }
    }

    private var weekOnWeekWeightChange: Double? {
        guard !workoutsLastWeek.isEmpty else { return nil }
        return totalWeight - totalWeightLastWeek
    }

    private var setCount: Int {
        workoutsThisWeek.reduce(0) { total, workout in
            total + workout.exercisesData.reduce(0) { $0 + $1.sets.filter(\.hasData).count }
        }
    }

    /// Workouts this week that beat an earlier best estimated 1RM
    private var workoutsWithPersonalRecords: Set<UUID> {
        Set(workoutsThisWeek.filter { workout in
            let earlier = allWorkouts.filter { $0.id != workout.id && $0.workoutDate <= workout.workoutDate }
            return !AnalyticsService.newPersonalRecords(
                in: workout.exercisesData,
                on: workout.workoutDate,
                comparedTo: earlier
            ).isEmpty
        }.map(\.id))
    }

    /// Horizontal swipe on the header or hero card changes week
    private var weekSwipe: some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { value in
                guard abs(value.translation.width) > abs(value.translation.height) * 1.5,
                      abs(value.translation.width) > 60 else { return }
                HapticManager.shared.trigger(.light)
                onWeekOffsetChange(value.translation.width > 0 ? weekOffset - 1 : weekOffset + 1)
            }
    }

    var body: some View {
        List {
            // Week header and goal hero (swipe either to change week)
            Section {
                VStack(spacing: Spacing.sm) {
                    WeekHeader(weekStart: currentWeekStart, weekOffset: weekOffset, onChange: onWeekOffsetChange)

                    WeekHeroCard(
                        workoutCount: workoutCount,
                        weeklyGoal: weeklyGoal,
                        volume: totalWeight,
                        volumeChange: workoutCount == 0 ? nil : weekOnWeekWeightChange,
                        setCount: setCount,
                        exerciseCount: exerciseCount
                    )
                }
                .contentShape(Rectangle())
                .simultaneousGesture(weekSwipe)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
            .listRowSeparator(.hidden)

            // Workouts for this week
            let prWorkouts = workoutsWithPersonalRecords
            ForEach(workoutsThisWeek) { workout in
                Button {
                    HapticManager.shared.trigger(.light)
                    onSelectWorkout(workout)
                } label: {
                    WorkoutCardView(workout: workout, hasPersonalRecord: prWorkouts.contains(workout.id))
                }
                .buttonStyle(PressableCardStyle())
                .matchedTransitionSource(id: workout.id, in: cardTransition)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                .listRowSeparator(.hidden)
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        onDeleteWorkout(workout)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }

            // Start (this week) below the week's workouts, or a rest-week note for empty past weeks
            if weekOffset == 0 || workoutsThisWeek.isEmpty {
                WeekStartCard(
                    isCurrentWeek: weekOffset == 0,
                    hasWorkouts: !workoutsThisWeek.isEmpty,
                    routineOptions: weekOffset == 0 ? routineOptions : [],
                    menuRoutines: routines,
                    inProgressName: activeWorkout.draft?.name,
                    onStartWorkout: onStartWorkout,
                    onStartRoutine: onStartRoutine,
                    onResume: { activeWorkout.resume() }
                )
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.appBackground)
    }
}


// Individual Stat Bubble
struct StatBubble: View {
    let value: String
    let label: String
    let icon: String
    var accentColor: Color = .accentColor
    var changePercentage: Double? = nil
    var absoluteChange: Int? = nil

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(accentColor)
                    .symbolRenderingMode(.hierarchical)
                    .frame(height: 50)

                Text(value)
                    .font(.metric())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(height: 14)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 8)

            // Change badge (top-left corner)
            if let percentage = changePercentage {
                HStack(spacing: 2) {
                    Image(systemName: percentage >= 0 ? "arrow.up" : "arrow.down")
                        .font(.caption2.weight(.heavy))
                    Text(String(format: "%.1f%%", abs(percentage)))
                        .font(.caption2.weight(.semibold))
                }
                .foregroundStyle(percentage >= 0 ? .positive : .secondary)
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .background(
                    (percentage >= 0 ? Color.positive.opacity(0.15) : Color.secondary.opacity(0.1)),
                    in: Capsule()
                )
                .padding(6)
            } else if let absolute = absoluteChange {
                HStack(spacing: 2) {
                    Image(systemName: absolute >= 0 ? "arrow.up" : "arrow.down")
                        .font(.caption2.weight(.heavy))
                    Text(TempusFormat.volumeChange(Double(absolute)))
                        .font(.caption2.weight(.semibold))
                }
                .foregroundStyle(absolute >= 0 ? .positive : .secondary)
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .background(
                    (absolute >= 0 ? Color.positive.opacity(0.15) : Color.secondary.opacity(0.1)),
                    in: Capsule()
                )
                .padding(6)
            }
        }
        .background(Color.cardBackground, in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
    }
}

#Preview {
    WorkoutsListView(showWorkoutLoggerFromOnboarding: .constant(false))
        .modelContainer(for: [Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])
}
