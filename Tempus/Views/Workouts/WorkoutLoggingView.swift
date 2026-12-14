//
//  WorkoutLoggingView.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI
import SwiftData

struct WorkoutLoggingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Query private var allExercises: [Exercise]

    @State private var workoutName: String
    @State private var workoutDate: Date
    @State private var workoutExercises: [WorkoutExerciseEntry] = []
    @State private var showingExercisePicker = false
    @State private var showingReorderSheet = false
    @State private var workoutNotes: String = ""
    @State private var selectedExerciseForHistory: Exercise?
    @State private var showingDiscardConfirmation = false
    @State private var saveErrorMessage: String?
    @State private var previousWorkoutData: [UUID: WorkoutExerciseData] = [:]
    @AppStorage(DeloadKey.weeks) private var deloadWeeksRaw: String = ""
    @AppStorage(DeloadKey.weightPercent) private var deloadWeightPercent: Int = DeloadService.defaultWeightPercent
    @State private var routineSessions: [WorkoutEntry] = []
    @State private var addedSuggestions: [RoutineSuggestion] = []
    @State private var skippedSuggestions: [RoutineSuggestion] = []
    @State private var showingRoutineSuggestions = true
    /// Set when saving a routine workout that differs from its routine
    @State private var showingSaveAsRoutine = false
    /// The saved workout completed this week's goal
    @State private var justMetGoal = false
    @FocusState private var focusedField: Bool
    /// When logging began, for the elapsed time (kept across drafts)
    @State private var startedAt: Date
    /// Shown after a successful save
    @State private var summary: WorkoutSummary?

    private let sourceRoutine: WorkoutRoutine?

    /// True once the user has entered anything worth keeping
    private var hasUnsavedChanges: Bool {
        !workoutNotes.isEmpty || workoutExercises.contains { $0.hasLoggedData || $0.notes?.isEmpty == false }
    }


    init(date: Date = Date(), routine: WorkoutRoutine? = nil, draft: WorkoutDraft? = nil) {
        self.sourceRoutine = routine

        if let draft {
            // Resuming an unfinished workout
            _workoutName = State(initialValue: draft.name)
            _workoutDate = State(initialValue: draft.date)
            _workoutNotes = State(initialValue: draft.notes)
            _workoutExercises = State(initialValue: draft.exercises.map { WorkoutExerciseEntry(from: $0) })
            _startedAt = State(initialValue: draft.startedAt ?? Date())
        } else if let routine = routine {
            _workoutName = State(initialValue: routine.name)
            _workoutDate = State(initialValue: date)
            _startedAt = State(initialValue: Date())

            // Pre-populate exercises from routine in the user's chosen order
            let entries = routine.orderedExercises.map { exercise in
                return WorkoutExerciseEntry(
                    exerciseID: exercise.id,
                    exerciseName: exercise.name,
                    isUnilateral: exercise.tags.contains(ExerciseTag.unilateral)
                )
            }
            _workoutExercises = State(initialValue: entries)
        } else {
            _workoutName = State(initialValue: "Workout")
            _workoutDate = State(initialValue: date)
            _startedAt = State(initialValue: Date())
        }
    }

    /// Save needs at least one exercise and a name
    private var canSave: Bool {
        !workoutExercises.isEmpty && !workoutName.isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                // Suggestions based on recent sessions of this routine
                if let routine = sourceRoutine, showingRoutineSuggestions,
                   !visibleAddedSuggestions.isEmpty || !skippedSuggestions.isEmpty {
                    Section {
                        RoutineSuggestionsBanner(
                            routineName: routine.name,
                            added: visibleAddedSuggestions,
                            skipped: skippedSuggestions,
                            onAdd: addSuggestion,
                            onAddToRoutine: addSuggestionToRoutine,
                            onRemoveFromRoutine: removeFromRoutine,
                            onDismiss: {
                                withAnimation { showingRoutineSuggestions = false }
                            }
                        )
                    }
                }

                // Name and date
                Section {
                    TextField("Workout Name", text: $workoutName)
                        .font(.title2.bold())

                    DatePicker("Date", selection: $workoutDate, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "en_GB"))
                }

                // One card per exercise
                ForEach($workoutExercises) { $exerciseEntry in
                    ExerciseCardSection(
                        entry: $exerciseEntry,
                        previousData: previousWorkoutData[exerciseEntry.exerciseID],
                        deloadPercent: isDeloadWeek ? deloadWeightPercent : nil,
                        onShowHistory: historyAction(for: exerciseEntry.exerciseID),
                        onRemove: { removeExercise(exerciseEntry) },
                        focusedField: $focusedField
                    )
                }

                // Add Exercise, then Finish at the end of the list
                Section {
                    Button {
                        showingExercisePicker = true
                    } label: {
                        Label("Add Exercise", systemImage: "plus.circle.fill")
                            .symbolRenderingMode(.hierarchical)
                    }

                    if !workoutExercises.isEmpty {
                        Button(action: requestSave) {
                            Label("Finish Workout", systemImage: "checkmark.circle.fill")
                                .symbolRenderingMode(.hierarchical)
                                .fontWeight(.semibold)
                        }
                        .disabled(!canSave)
                    }
                }

                // Notes Section
                Section {
                    TextField("Workout notes (optional)", text: $workoutNotes, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("Notes")
                }
            }
            .listStyle(.insetGrouped)
            .environment(\.defaultMinListRowHeight, 28)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Minimise: keeps the workout in the bar above the tab bar
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: minimise) {
                        Image(systemName: "chevron.down")
                            .accessibilityLabel("Minimise workout")
                    }
                }

                // Deload guidance lives behind an icon rather than a banner
                if isDeloadWeek {
                    ToolbarItem(placement: .topBarLeading) {
                        DeloadInfoButton(weightPercent: deloadWeightPercent)
                    }
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showingReorderSheet = true
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                            .accessibilityLabel("Reorder exercises")
                    }
                    .disabled(workoutExercises.count < 2)

                    saveAsRoutineButton
                }

                // Kept apart from the others so it isn't hit by mistake
                ToolbarSpacer(.fixed, placement: .topBarTrailing)

                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: requestDiscard) {
                        Image(systemName: "trash")
                            .accessibilityLabel("Discard workout")
                    }
                    .tint(.red)
                    .confirmationDialog("Discard this workout?", isPresented: $showingDiscardConfirmation, titleVisibility: .visible) {
                        Button("Discard Workout", role: .destructive) {
                            discardAndDismiss()
                        }
                        Button("Keep Logging", role: .cancel) {}
                    } message: {
                        Text("The exercises and sets you've entered will be lost.")
                    }
                }
            }
            .safeAreaBar(edge: .bottom) {
                LoggingBottomBar(
                    startedAt: Calendar.current.isDateInToday(workoutDate) ? startedAt : nil,
                    loggedSets: loggedSetCount,
                    exerciseCount: workoutExercises.count,
                    isCompact: focusedField,
                    canFinish: canSave,
                    onAddExercise: { showingExercisePicker = true },
                    onFinish: requestSave
                )
            }
            .animation(.snappy, value: focusedField)
            .sheet(isPresented: $showingSaveAsRoutine) {
                SaveWorkoutAsTemplateView(workoutExercises: workoutExercises, defaultName: workoutName)
            }
            .fullScreenCover(item: $summary, onDismiss: {
                // Let the home screen's ring celebrate once it's visible again
                if justMetGoal { ActiveWorkoutStore.shared.celebrateGoalOnReturn = true }
                dismiss()
            }) { summary in
                WorkoutSummaryView(summary: summary)
            }
            .sheet(isPresented: $showingExercisePicker) {
                ExercisePickerView(selectedExercises: $workoutExercises, routine: sourceRoutine)
            }
            .sheet(isPresented: $showingReorderSheet) {
                WorkoutExerciseReorderView(exercises: $workoutExercises)
            }
            .sheet(item: $selectedExerciseForHistory) { exercise in
                ExerciseHistoryView(exercise: exercise)
            }
            .saveErrorAlert(message: $saveErrorMessage)
            .task {
                previousWorkoutData = loadPreviousWorkoutData()
                loadRoutineSuggestions()
                syncLiveActivity()
            }
            .onChange(of: liveActivityState) { syncLiveActivity() }
            .onChange(of: workoutDate) { syncLiveActivity() }
            .onAppear { ActiveWorkoutStore.shared.isLoggerOpen = true }
            .onDisappear { ActiveWorkoutStore.shared.isLoggerOpen = false }
            .onChange(of: scenePhase) { _, phase in
                // Keep a draft in case iOS terminates the app while it's in the background
                if phase != .active && !workoutExercises.isEmpty {
                    ActiveWorkoutStore.shared.save(currentDraft)
                }
            }
        }
    }

    private var currentDraft: WorkoutDraft {
        WorkoutDraft(
            name: workoutName,
            date: workoutDate,
            routineID: sourceRoutine?.id,
            notes: workoutNotes,
            exercises: workoutExercises.map { $0.toData() },
            startedAt: startedAt
        )
    }

    // MARK: - Routine Suggestions

    /// Suggestions not already in this workout
    private var visibleAddedSuggestions: [RoutineSuggestion] {
        let inWorkout = Set(workoutExercises.map(\.exerciseID))
        return addedSuggestions.filter { !inWorkout.contains($0.exerciseID) }
    }

    private func loadRoutineSuggestions() {
        guard let routine = sourceRoutine, routineSessions.isEmpty else { return }
        routineSessions = WorkoutSuggestionService.recentSessions(of: routine)
        addedSuggestions = WorkoutSuggestionService.addedExercises(
            for: routine,
            sessions: routineSessions,
            exercises: allExercises
        )
        skippedSuggestions = WorkoutSuggestionService.skippedExercises(for: routine, sessions: routineSessions)
    }

    /// Adds a suggested exercise where it's usually done, but not before what's already logged
    private func addSuggestion(_ suggestion: RoutineSuggestion) {
        guard let exercise = allExercises.first(where: { $0.id == suggestion.exerciseID }) else { return }
        let index = WorkoutSuggestionService.suggestedInsertionIndex(
            for: exercise.id,
            in: workoutExercises,
            basedOn: routineSessions
        )
        HapticManager.shared.trigger(.light)
        withAnimation(.spring(response: 0.3)) {
            workoutExercises.insert(
                WorkoutExerciseEntry(
                    exerciseID: exercise.id,
                    exerciseName: exercise.name,
                    isUnilateral: exercise.tags.contains(ExerciseTag.unilateral)
                ),
                at: index
            )
        }
    }

    /// Adds to this workout and permanently to the routine, in its usual position
    private func addSuggestionToRoutine(_ suggestion: RoutineSuggestion) {
        guard let routine = sourceRoutine,
              let exercise = allExercises.first(where: { $0.id == suggestion.exerciseID }) else { return }

        var ordered = routine.orderedExercises
        let usual = WorkoutSuggestionService.usualIndex(
            for: exercise.id,
            in: ordered.map(\.id),
            basedOn: routineSessions
        )
        ordered.insert(exercise, at: min(usual ?? ordered.count, ordered.count))
        routine.setExercises(ordered)

        if let error = modelContext.saveOrRollback() {
            saveErrorMessage = error
            return
        }

        addSuggestion(suggestion)
        addedSuggestions.removeAll { $0.exerciseID == suggestion.exerciseID }
        HapticManager.shared.trigger(.success)
    }

    /// Removes a routine exercise that hasn't been done lately. Also removes it from
    /// this workout if nothing has been logged for it yet.
    private func removeFromRoutine(_ suggestion: RoutineSuggestion) {
        guard let routine = sourceRoutine else { return }

        routine.setExercises(routine.orderedExercises.filter { $0.id != suggestion.exerciseID })
        if let error = modelContext.saveOrRollback() {
            saveErrorMessage = error
            return
        }

        HapticManager.shared.trigger(.success)
        withAnimation(.spring(response: 0.3)) {
            skippedSuggestions.removeAll { $0.exerciseID == suggestion.exerciseID }
            workoutExercises.removeAll { $0.exerciseID == suggestion.exerciseID && !$0.hasLoggedData }
        }
    }

    /// Saves the workout as a new routine. Only when it has drifted from the routine it
    /// was started from is there a choice to make, so only then is it a menu.
    @ViewBuilder
    private var saveAsRoutineButton: some View {
        if let routine = sourceRoutine, differsFromRoutine, !workoutExercises.isEmpty {
            Menu {
                Button(action: updateSourceRoutine) {
                    Label("Update \(routine.name)", systemImage: "arrow.triangle.2.circlepath")
                }
                Button {
                    showingSaveAsRoutine = true
                } label: {
                    Label("Save as New Routine…", systemImage: "plus.square.on.square")
                }
            } label: {
                Image(systemName: "plus.square.on.square")
                    .accessibilityLabel("Save to routine")
            }
        } else {
            Button {
                showingSaveAsRoutine = true
            } label: {
                Image(systemName: "plus.square.on.square")
                    .accessibilityLabel("Save as routine")
            }
            .disabled(workoutExercises.isEmpty)
        }
    }

    /// Discard is one tap away in the toolbar, so confirm if anything would be lost:
    /// logged sets, notes, or exercises picked by hand
    private func requestDiscard() {
        let pickedExercises = sourceRoutine == nil ? !workoutExercises.isEmpty : differsFromRoutine
        if hasUnsavedChanges || pickedExercises {
            showingDiscardConfirmation = true
        } else {
            discardAndDismiss()
        }
    }

    private func discardAndDismiss() {
        ActiveWorkoutStore.shared.clear()
        dismiss()
    }

    /// Closes the logger but keeps the workout going (shown above the tab bar).
    /// An empty workout has nothing to keep, so it's simply closed.
    private func minimise() {
        HapticManager.shared.trigger(.light)
        ActiveWorkoutStore.shared.save(currentDraft)
        dismiss()
    }

    /// Whether this workout's week is marked as a deload week
    private var isDeloadWeek: Bool {
        DeloadService.isDeloadWeek(workoutDate, raw: deloadWeeksRaw)
    }

    /// Most recent logged data for each exercise, fetched once when the screen opens.
    /// Sessions in deload weeks are skipped (so suggestions never compound or carry
    /// deload weights forward), unless an exercise has only ever been done in one.
    private func loadPreviousWorkoutData() -> [UUID: WorkoutExerciseData] {
        let descriptor = FetchDescriptor<WorkoutEntry>(sortBy: [SortDescriptor(\.workoutDate, order: .reverse)])
        let workouts = (try? modelContext.fetch(descriptor)) ?? []
        var normal: [UUID: WorkoutExerciseData] = [:]
        var any: [UUID: WorkoutExerciseData] = [:]
        for workout in workouts {
            let inDeloadWeek = DeloadService.isDeloadWeek(workout.workoutDate, raw: deloadWeeksRaw)
            for exerciseData in workout.exercisesData {
                if any[exerciseData.exerciseID] == nil {
                    any[exerciseData.exerciseID] = exerciseData
                }
                if !inDeloadWeek && normal[exerciseData.exerciseID] == nil {
                    normal[exerciseData.exerciseID] = exerciseData
                }
            }
        }
        return any.merging(normal) { _, normalSession in normalSession }
    }

    /// Opens lift history, if the exercise is still in the library
    private func historyAction(for exerciseID: UUID) -> (() -> Void)? {
        guard let exercise = allExercises.first(where: { $0.id == exerciseID }) else { return nil }
        return { selectedExerciseForHistory = exercise }
    }

    /// What the Lock Screen / Dynamic Island shows
    private var liveActivityState: WorkoutActivityAttributes.ContentState {
        .init(
            workoutName: workoutName.isEmpty ? "Workout" : workoutName,
            loggedSets: loggedSetCount,
            exerciseCount: workoutExercises.count
        )
    }

    /// Live Activity runs while logging today's workout (a past date has no live timer)
    private func syncLiveActivity() {
        if Calendar.current.isDateInToday(workoutDate) {
            WorkoutActivityController.shared.startOrUpdate(state: liveActivityState, startedAt: startedAt)
        } else {
            WorkoutActivityController.shared.endAll()
        }
    }

    /// Sets with a weight or reps entered
    private var loggedSetCount: Int {
        workoutExercises.reduce(0) { $0 + $1.sets.filter(\.hasData).count }
    }

    private func removeExercise(_ exercise: WorkoutExerciseEntry) {
        HapticManager.shared.trigger(.light)
        workoutExercises.removeAll { $0.id == exercise.id }
    }

    /// Finish never prompts about the routine; it can be updated from the ⋯ menu
    private func requestSave() {
        saveWorkout()
    }

    /// The workout's exercises in order (each once), whether or not sets are logged yet
    private var workoutExerciseIDs: [UUID] {
        var seen = Set<UUID>()
        return workoutExercises.map(\.exerciseID).filter { seen.insert($0).inserted }
    }

    /// The workout came from a routine and its exercises or order now differ from it
    private var differsFromRoutine: Bool {
        guard let routine = sourceRoutine else { return false }
        return routine.orderedExerciseIDs != workoutExerciseIDs
    }

    /// Makes the routine match this workout's exercises and order
    private func updateSourceRoutine() {
        guard let routine = sourceRoutine else { return }
        let library = Dictionary(allExercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        routine.setExercises(workoutExerciseIDs.compactMap { library[$0] })
        if let error = modelContext.saveOrRollback() {
            saveErrorMessage = error
            HapticManager.shared.trigger(.error)
            return
        }
        HapticManager.shared.trigger(.success)
    }

    private func saveWorkout() {

        let exercisesData = workoutExercises.map { $0.toData() }
        let previousWorkouts = (try? modelContext.fetch(FetchDescriptor<WorkoutEntry>())) ?? []
        let newRecords = AnalyticsService.newPersonalRecords(
            in: exercisesData,
            on: workoutDate,
            comparedTo: previousWorkouts
        )

        let workout = WorkoutEntry(
            name: workoutName,
            date: workoutDate,
            routine: sourceRoutine,
            exercisesData: exercisesData,
            notes: workoutNotes.isEmpty ? nil : workoutNotes
        )
        // Only meaningful when logged live, today
        let duration = Calendar.current.isDateInToday(workoutDate) ? Date().timeIntervalSince(startedAt) : nil

        // Did this workout complete this week's goal? Celebrated on the summary, then on the ring
        let calendar = Calendar.current
        let thisWeek = calendar.startOfWeek(for: Date())
        let goal = UserDefaults.shared.weeklyWorkoutGoal
        let weekCountBefore = previousWorkouts.filter { calendar.startOfWeek(for: $0.workoutDate) == thisWeek }.count
        let completesGoal = calendar.startOfWeek(for: workoutDate) == thisWeek
            && goal > 0 && weekCountBefore < goal && weekCountBefore + 1 >= goal

        modelContext.insert(workout)

        // Save immediately so widgets can read the data. On failure keep the
        // screen open so nothing the user entered is lost.
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            ActiveWorkoutStore.shared.save(currentDraft)
            saveErrorMessage = error.localizedDescription
            HapticManager.shared.trigger(.error)
            return
        }

        WorkoutDurationStore.setDuration(duration, for: workout.id)
        ActiveWorkoutStore.shared.clear()
        HapticManager.shared.trigger(.success)
        WidgetRefresher.reloadAll()

        // Show the summary; dismissing it closes the logger
        justMetGoal = completesGoal
        summary = WorkoutSummary(
            name: workoutName,
            duration: duration,
            volume: workout.totalVolume,
            setCount: exercisesData.reduce(0) { $0 + $1.sets.filter(\.hasData).count },
            exerciseCount: exercisesData.filter { $0.sets.contains(where: \.hasData) }.count,
            personalRecords: newRecords,
            goalMet: completesGoal ? WorkoutSummary.GoalMet(
                workouts: weekCountBefore + 1,
                goal: goal,
                streak: AnalyticsService.currentStreak(workouts: previousWorkouts + [workout], weeklyGoal: goal)
            ) : nil
        )
    }
}

// Temporary model for UI state (before saving to WorkoutEntry)
struct WorkoutExerciseEntry: Identifiable {
    let id = UUID()
    let exerciseID: UUID
    let exerciseName: String
    let isUnilateral: Bool
    var sets: [WorkoutSet]
    var notes: String?

    // Init for new exercise (empty set)
    init(exerciseID: UUID, exerciseName: String, isUnilateral: Bool = false) {
        self.exerciseID = exerciseID
        self.exerciseName = exerciseName
        self.isUnilateral = isUnilateral
        // Initialize with one empty set (no default weight/reps)
        self.sets = [WorkoutSet(setNumber: 1, weightsAndReps: [WeightRep(weight: 0, reps: 0)])]
        self.notes = nil
    }

    // Init for editing existing exercise
    init(exerciseID: UUID, exerciseName: String, isUnilateral: Bool = false, sets: [WorkoutSet], notes: String?) {
        self.exerciseID = exerciseID
        self.exerciseName = exerciseName
        self.isUnilateral = isUnilateral
        self.sets = sets
        self.notes = notes
    }

    // Init from existing workout data
    init(from data: WorkoutExerciseData) {
        self.exerciseID = data.exerciseID
        self.exerciseName = data.exerciseName
        self.isUnilateral = data.isUnilateral
        self.sets = data.sets
        self.notes = data.notes
    }

    /// Convert to the persisted representation
    func toData() -> WorkoutExerciseData {
        WorkoutExerciseData(
            exerciseID: exerciseID,
            exerciseName: exerciseName,
            isUnilateral: isUnilateral,
            sets: sets,
            notes: notes
        )
    }
}

/// An in-progress workout, kept so it can be resumed if the app is closed mid-session
struct WorkoutDraft: Codable {
    var name: String
    var date: Date
    var routineID: UUID?
    var notes: String
    var exercises: [WorkoutExerciseData]
    /// When logging began (nil for drafts saved before this was tracked)
    var startedAt: Date?

    private static let key = "workoutDraft"

    static func load() -> WorkoutDraft? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WorkoutDraft.self, from: data)
    }

    static func save(_ draft: WorkoutDraft) {
        guard let data = try? JSONEncoder().encode(draft) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

// Exercise picker sheet
struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Exercise.name) private var allExercises: [Exercise]
    @Binding var selectedExercises: [WorkoutExerciseEntry]
    /// Routine the workout was started from, used for suggestions
    var routine: WorkoutRoutine? = nil
    /// Muscle groups in display order, fixed when the picker opens so the list doesn't jump
    @State private var sectionOrder: [String] = []
    @State private var suggestions: [Exercise] = []
    @State private var searchText = ""
    @State private var showingExerciseForm = false
    /// Where exercises added in this session start going (after the last logged exercise)
    @State private var insertionAnchor: Int?
    /// Entries added while the picker has been open, in the order they were picked
    @State private var addedEntryIDs: [UUID] = []
    /// Last session's top set per exercise ("75kg × 9"), worked out once on open
    @State private var lastTopSets: [UUID: String] = [:]

    var filteredExercises: [Exercise] {
        let available = allExercises.filter { !$0.isArchived }
        if searchText.isEmpty {
            return available
        } else {
            return available.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
    }

    var groupedExercises: [String: [Exercise]] {
        Dictionary(grouping: filteredExercises) { $0.muscleGroup }
    }

    /// Muscle groups with the workout's own groups first
    private var orderedGroups: [String] {
        groupedExercises.keys.sorted { lhs, rhs in
            let left = sectionOrder.firstIndex(of: lhs) ?? .max
            let right = sectionOrder.firstIndex(of: rhs) ?? .max
            return left != right ? left < right : lhs < rhs
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if searchText.isEmpty && !suggestions.isEmpty {
                    Section {
                        ForEach(suggestions) { exercise in
                            exerciseRow(exercise)
                        }
                    } header: {
                        Label("Suggested", systemImage: "sparkles")
                    }
                }

                ForEach(orderedGroups, id: \.self) { muscleGroup in
                    Section {
                        ForEach(groupedExercises[muscleGroup] ?? []) { exercise in
                            exerciseRow(exercise)
                        }
                    } header: {
                        if let group = MuscleGroup(rawValue: muscleGroup) {
                            Label(muscleGroup, systemImage: group.icon)
                        } else {
                            Text(muscleGroup)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("Add Exercises")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search exercises")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        showingExerciseForm = true
                    } label: {
                        Image(systemName: "plus")
                            .accessibilityLabel("Add exercise")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingExerciseForm) {
                ExerciseFormView(onExerciseCreated: { newExercise in
                    // Auto-select the newly created exercise
                    insert(WorkoutExerciseEntry(
                        exerciseID: newExercise.id,
                        exerciseName: newExercise.name,
                        isUnilateral: newExercise.tags.contains(ExerciseTag.unilateral)
                    ))
                    HapticManager.shared.trigger(.success)
                })
            }
            .task {
                loadSuggestions()
            }
        }
    }

    private func exerciseRow(_ exercise: Exercise) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                addExercise(exercise)
            }
        } label: {
            HStack(spacing: Spacing.xs) {
                Text(exercise.name)
                    .lineLimit(1)
                Spacer(minLength: Spacing.xs)
                if let last = lastTopSets[exercise.id] {
                    Text(last)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if isSelected(exercise) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.accent)
                        .symbolRenderingMode(.hierarchical)
                }
            }
        }
    }

    /// Works out section order and suggestions once, from the workout as it was when opened
    private func loadSuggestions() {
        guard sectionOrder.isEmpty else { return }
        let active = allExercises.filter { !$0.isArchived }
        sectionOrder = WorkoutSuggestionService.muscleGroupOrder(
            for: selectedExercises,
            allGroups: Array(Set(active.map(\.muscleGroup))),
            exercises: allExercises
        )
        let workouts = (try? modelContext.fetch(FetchDescriptor<WorkoutEntry>())) ?? []
        suggestions = WorkoutSuggestionService.pickerSuggestions(
            for: selectedExercises,
            routine: routine,
            exercises: allExercises,
            workouts: workouts
        )

        // Newest workout first, so the first top set seen per exercise is the latest
        var tops: [UUID: String] = [:]
        for workout in workouts.sorted(by: { $0.workoutDate > $1.workoutDate }) {
            for data in workout.exercisesData where tops[data.exerciseID] == nil {
                let logged = data.allWeightReps.filter { $0.weight > 0 || $0.reps > 0 }
                guard let top = logged.max(by: { ($0.weight, $0.reps) < ($1.weight, $1.reps) }) else { continue }
                tops[data.exerciseID] = top.weight > 0 ? "\(TempusFormat.weight(top.weight))kg × \(top.reps)" : "\(top.reps) reps"
            }
        }
        lastTopSets = tops
    }

    private func isSelected(_ exercise: Exercise) -> Bool {
        selectedExercises.contains { $0.exerciseID == exercise.id }
    }

    private func addExercise(_ exercise: Exercise) {
        HapticManager.shared.trigger(.selection)
        if let index = selectedExercises.firstIndex(where: { $0.exerciseID == exercise.id }) {
            // Deselect. Removing an existing exercise above the anchor shifts it up by one.
            let removed = selectedExercises.remove(at: index)
            if addedEntryIDs.contains(removed.id) {
                addedEntryIDs.removeAll { $0 == removed.id }
            } else if let anchor = insertionAnchor, index < anchor {
                insertionAnchor = anchor - 1
            }
        } else {
            insert(WorkoutExerciseEntry(
                exerciseID: exercise.id,
                exerciseName: exercise.name,
                isUnilateral: exercise.tags.contains(ExerciseTag.unilateral)
            ))
        }
    }

    /// Inserts after the last exercise with logged sets (top if none), keeping
    /// multiple picks from this session in the order they were tapped.
    private func insert(_ entry: WorkoutExerciseEntry) {
        let anchor = insertionAnchor ?? WorkoutSuggestionService.nextExerciseIndex(in: selectedExercises)
        insertionAnchor = anchor
        let index = min(anchor + addedEntryIDs.count, selectedExercises.count)
        selectedExercises.insert(entry, at: index)
        addedEntryIDs.append(entry.id)
    }
}

// Reorder modal for workout exercises
struct WorkoutExerciseReorderView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var exercises: [WorkoutExerciseEntry]
    @State private var workingCopy: [WorkoutExerciseEntry]

    init(exercises: Binding<[WorkoutExerciseEntry]>) {
        self._exercises = exercises
        self._workingCopy = State(initialValue: exercises.wrappedValue)
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(workingCopy) { exercise in
                    Text(exercise.exerciseName)
                }
                .onMove(perform: moveExercise)
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Reorder Exercises")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        // Discard changes - don't update the binding
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        // Save changes - update the binding
                        exercises = workingCopy
                        dismiss()
                    }
                }
            }
        }
    }

    private func moveExercise(from source: IndexSet, to destination: Int) {
        workingCopy.move(fromOffsets: source, toOffset: destination)
        HapticManager.shared.trigger(.light)
    }
}

#Preview {
    WorkoutLoggingView()
        .modelContainer(for: [Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])
}