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
    @State private var pendingRoutineChanges: RoutineChanges?
    @FocusState private var focusedField: Bool

    // Track if name was from routine to auto-update it
    private let routineName: String?
    private let isFromRoutine: Bool
    private let sourceRoutine: WorkoutRoutine?

    /// True once the user has entered anything worth keeping
    private var hasUnsavedChanges: Bool {
        !workoutNotes.isEmpty || workoutExercises.contains { $0.hasLoggedData || $0.notes?.isEmpty == false }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateStyle = .medium
        return formatter
    }()

    init(date: Date = Date(), routine: WorkoutRoutine? = nil, draft: WorkoutDraft? = nil) {
        self.sourceRoutine = routine

        if let draft {
            // Resuming an unfinished workout
            self.routineName = routine?.name
            self.isFromRoutine = routine != nil
            _workoutName = State(initialValue: draft.name)
            _workoutDate = State(initialValue: draft.date)
            _workoutNotes = State(initialValue: draft.notes)
            _workoutExercises = State(initialValue: draft.exercises.map { WorkoutExerciseEntry(from: $0) })
        } else if let routine = routine {
            self.routineName = routine.name
            self.isFromRoutine = true
            _workoutName = State(initialValue: "\(routine.name) - \(Self.dateFormatter.string(from: date))")
            _workoutDate = State(initialValue: date)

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
            self.routineName = nil
            self.isFromRoutine = false
            _workoutName = State(initialValue: "Workout - \(Self.dateFormatter.string(from: date))")
            _workoutDate = State(initialValue: date)
        }
    }

    /// Save needs at least one exercise and a name
    private var canSave: Bool {
        !workoutExercises.isEmpty && !workoutName.isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                // Deload week guidance
                if isDeloadWeek {
                    Section {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Deload Week")
                                    .font(.subheadline.weight(.semibold))
                                Text("~\(deloadWeightPercent)% weight, about half the sets. Stop well short of failure.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "arrow.down.right.circle.fill")
                                .foregroundStyle(.recovery)
                                .symbolRenderingMode(.hierarchical)
                        }
                    }
                    .listRowBackground(Color.recovery.opacity(0.12))
                }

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

                // Header Section - Workout Name and Date
                Section {
                    TextField("Workout Name", text: $workoutName)
                        .font(.title2.bold())

                    DatePicker("Date", selection: $workoutDate, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "en_GB"))
                        .onChange(of: workoutDate) { oldValue, newValue in
                            updateWorkoutNameIfNeeded(for: newValue)
                        }
                } header: {
                    Label("Workout Details", systemImage: "figure.strengthtraining.traditional")
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.accent)
                }

                // Exercises Section
                if !workoutExercises.isEmpty {
                    ForEach($workoutExercises) { $exerciseEntry in
                        Section {
                            ExerciseEntryView(
                                exerciseEntry: $exerciseEntry,
                                previousData: previousWorkoutData[exerciseEntry.exerciseID],
                                deloadPercent: isDeloadWeek ? deloadWeightPercent : nil,
                                focusedField: $focusedField
                            )
                        } header: {
                            HStack(spacing: 8) {
                                // Tapping the name opens the exercise's lift history
                                if let exercise = allExercises.first(where: { $0.id == exerciseEntry.exerciseID }) {
                                    Button {
                                        HapticManager.shared.trigger(.light)
                                        selectedExerciseForHistory = exercise
                                    } label: {
                                        HStack(spacing: 6) {
                                            Text(exerciseEntry.exerciseName)
                                                .font(.headline)
                                                .foregroundStyle(.primary)

                                            Image(systemName: "clock.arrow.circlepath")
                                                .font(.caption)
                                                .symbolRenderingMode(.hierarchical)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .buttonStyle(.borderless)
                                } else {
                                    Text(exerciseEntry.exerciseName)
                                        .font(.headline)
                                }

                                // Unilateral badge (if applicable)
                                if exerciseEntry.isUnilateral {
                                    Text("Unilateral")
                                        .font(.caption)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.insetBackground, in: Capsule())
                                }

                                Spacer()

                                Button(role: .destructive) {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        removeExercise(exerciseEntry)
                                    }
                                } label: {
                                    Image(systemName: "trash")
                                        .accessibilityLabel("Remove exercise")
                                        .font(.caption)
                                        .symbolRenderingMode(.hierarchical)
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                }

                // Add Exercise Button
                Section {
                    Button {
                        showingExercisePicker = true
                    } label: {
                        Label("Add Exercise", systemImage: "plus.circle.fill")
                            .symbolRenderingMode(.hierarchical)
                    }
                }

                // Notes Section
                Section {
                    TextField("Workout notes (optional)", text: $workoutNotes, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Label("Notes", systemImage: "note.text")
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                }
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasUnsavedChanges {
                            showingDiscardConfirmation = true
                        } else {
                            discardAndDismiss()
                        }
                    }
                    .confirmationDialog("Discard this workout?", isPresented: $showingDiscardConfirmation, titleVisibility: .visible) {
                        Button("Discard Workout", role: .destructive) {
                            discardAndDismiss()
                        }
                        Button("Keep Logging", role: .cancel) {}
                    } message: {
                        Text("The sets you've entered will be lost.")
                    }
                }

                ToolbarItem(placement: .automatic) {
                    Button {
                        showingReorderSheet = true
                    } label: {
                        Image(systemName: "line.3.horizontal")
                            .accessibilityLabel("Reorder exercises")
                    }
                    .disabled(workoutExercises.count < 2)
                }

                ToolbarItem(placement: .automatic) {
                    Button {
                        showingExercisePicker = true
                    } label: {
                        Image(systemName: "plus")
                            .accessibilityLabel("Add exercise")
                    }
                }

                ToolbarSpacer(.fixed)

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        requestSave()
                    }
                    .buttonStyle(.glassProminent)
                    // Prominent glass doesn't dim when disabled, so grey it out explicitly
                    .tint(canSave ? Color.accentColor : Color(uiColor: .systemGray3))
                    .disabled(!canSave)
                    .alert(
                        "Update \(sourceRoutine?.name ?? "Routine")?",
                        isPresented: Binding(
                            get: { pendingRoutineChanges != nil },
                            set: { if !$0 { pendingRoutineChanges = nil } }
                        ),
                        presenting: pendingRoutineChanges
                    ) { changes in
                        Button("Update Routine") {
                            saveWorkout(updatingRoutineWith: changes)
                        }
                        Button("Save Workout Only") {
                            saveWorkout()
                        }
                        Button("Cancel", role: .cancel) {}
                    } message: { changes in
                        Text("This workout differs from the routine:\n\n\(changes.summary)\n\nUpdate the routine to match what you did?")
                    }
                }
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
            }
            .onChange(of: scenePhase) { _, phase in
                // Keep a draft in case iOS terminates the app while it's in the background
                if phase != .active && !workoutExercises.isEmpty {
                    WorkoutDraft.save(currentDraft)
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
            exercises: workoutExercises.map { $0.toData() }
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

    private func discardAndDismiss() {
        WorkoutDraft.clear()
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

    private func removeExercise(_ exercise: WorkoutExerciseEntry) {
        HapticManager.shared.trigger(.light)
        workoutExercises.removeAll { $0.id == exercise.id }
    }

    private func updateWorkoutNameIfNeeded(for date: Date) {
        // Auto-update workout name when date changes
        if isFromRoutine, let routineName = routineName {
            // From routine: "Routine Name - Date"
            workoutName = "\(routineName) - \(Self.dateFormatter.string(from: date))"
        } else {
            // Quick log: "Workout - Date"
            workoutName = "Workout - \(Self.dateFormatter.string(from: date))"
        }
    }

    /// For routine workouts that differ from the routine, ask whether to update it first
    private func requestSave() {
        if let routine = sourceRoutine,
           let changes = WorkoutSuggestionService.routineChanges(for: routine, entries: workoutExercises) {
            pendingRoutineChanges = changes
        } else {
            saveWorkout()
        }
    }

    /// Saves the workout, optionally updating the routine to the logged exercises in one save
    private func saveWorkout(updatingRoutineWith changes: RoutineChanges? = nil) {
        if let changes, let routine = sourceRoutine {
            let library = Dictionary(allExercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            routine.setExercises(changes.loggedOrder.compactMap { library[$0] })
        }

        let workout = WorkoutEntry(
            name: workoutName,
            date: workoutDate,
            routine: sourceRoutine,
            exercisesData: workoutExercises.map { $0.toData() },
            notes: workoutNotes.isEmpty ? nil : workoutNotes
        )

        modelContext.insert(workout)

        // Save immediately so widgets can read the data. On failure keep the
        // screen open so nothing the user entered is lost.
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            WorkoutDraft.save(currentDraft)
            saveErrorMessage = error.localizedDescription
            HapticManager.shared.trigger(.error)
            return
        }

        WorkoutDraft.clear()
        HapticManager.shared.trigger(.success)
        WidgetRefresher.reloadAll()
        dismiss()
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

// Exercise entry view with sets
struct ExerciseEntryView: View {
    @Binding var exerciseEntry: WorkoutExerciseEntry
    let previousData: WorkoutExerciseData?
    /// Set during a deload week: suggestions are scaled to this percentage with about half the sets
    var deloadPercent: Int? = nil
    @FocusState.Binding var focusedField: Bool

    var body: some View {
        VStack(spacing: 12) {
            // Deload guidance for this exercise
            if let deloadPercent, let previous = previousData, !previous.sets.isEmpty {
                Label {
                    Text("Deload: \(DeloadService.deloadSetCount(from: previous.sets.count)) set\(DeloadService.deloadSetCount(from: previous.sets.count) == 1 ? "" : "s") at ↓\(deloadPercent)% of your last normal session")
                } icon: {
                    Image(systemName: "arrow.down.right")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.recovery)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Previous workout preview
            if let previous = previousData {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Last Session")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    HStack(spacing: 4) {
                        ForEach(previous.sets.prefix(3), id: \.id) { set in
                            Button {
                                addSetFromPrevious(set)
                            } label: {
                                Text(set.displayText)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.insetBackground, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        if previous.sets.count > 3 {
                            Text("+\(previous.sets.count - 3)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
            }

            // Sets
            ForEach($exerciseEntry.sets) { $set in
                HStack {
                    SetEntryRow(
                        set: $set,
                        previousSet: previousSet(for: set),
                        isDeloadSuggestion: deloadPercent != nil,
                        focusedField: $focusedField
                    )

                    // Delete set button (only show if more than 1 set)
                    if exerciseEntry.sets.count > 1 {
                        Button(role: .destructive) {
                            deleteSet(set)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .accessibilityLabel("Remove set")
                                .foregroundStyle(.red)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }

            // Add Set Buttons (Repeat and Blank)
            HStack(spacing: 12) {
                // Repeat Set (left, primary)
                Button {
                    repeatSet()
                } label: {
                    Label("Repeat Set", systemImage: "arrow.counterclockwise.circle.fill")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(exerciseEntry.sets.isEmpty)

                // Add Blank Set (right, secondary)
                Button {
                    addSet()
                } label: {
                    Label("Add Set", systemImage: "plus.circle")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .labelStyle(.titleOnly)

            // Exercise Notes (only show if notes exist)
            if let notes = exerciseEntry.notes, !notes.isEmpty {
                TextField("Exercise notes", text: Binding(
                    get: { exerciseEntry.notes ?? "" },
                    set: { exerciseEntry.notes = $0.isEmpty ? nil : $0 }
                ), axis: .vertical)
                .lineLimit(2...4)
                .font(.caption)
            }
        }
    }

    /// The matching set from last session (same position, or last session's final set
    /// if this session has more sets), used for placeholders and quick fill
    /// During a deload, only the first ~half of sets get suggestions, scaled down.
    private func previousSet(for set: WorkoutSet) -> WorkoutSet? {
        guard let previousSets = previousData?.sets, !previousSets.isEmpty else { return nil }
        let index = exerciseEntry.sets.firstIndex { $0.id == set.id } ?? 0

        if let deloadPercent {
            guard index < DeloadService.deloadSetCount(from: previousSets.count) else { return nil }
            return DeloadService.deloadSet(from: previousSets[min(index, previousSets.count - 1)], percent: deloadPercent)
        }

        return index < previousSets.count ? previousSets[index] : previousSets.last
    }

    private func addSet() {
        let newSetNumber = exerciseEntry.sets.count + 1
        HapticManager.shared.trigger(.light)
        exerciseEntry.sets.append(WorkoutSet(setNumber: newSetNumber, weightsAndReps: [WeightRep(weight: 0, reps: 0)]))
    }

    private func repeatSet() {
        guard let lastSet = exerciseEntry.sets.last else { return }
        let newSetNumber = exerciseEntry.sets.count + 1
        HapticManager.shared.trigger(.light)

        // Copy all weight/rep pairs from the last set (including drop sets)
        let copiedWeightsAndReps = lastSet.weightsAndReps.map { wr in
            WeightRep(weight: wr.weight, reps: wr.reps)
        }

        exerciseEntry.sets.append(WorkoutSet(setNumber: newSetNumber, weightsAndReps: copiedWeightsAndReps))
    }

    private func addSetFromPrevious(_ previousSet: WorkoutSet) {
        let newSetNumber = exerciseEntry.sets.count + 1
        HapticManager.shared.trigger(.selection)

        // Copy all weight/rep pairs from the previous set (including drop sets)
        let copiedWeightsAndReps = previousSet.weightsAndReps.map { wr in
            WeightRep(weight: wr.weight, reps: wr.reps)
        }

        exerciseEntry.sets.append(WorkoutSet(setNumber: newSetNumber, weightsAndReps: copiedWeightsAndReps))
    }

    private func deleteSet(_ set: WorkoutSet) {
        HapticManager.shared.trigger(.light)
        exerciseEntry.sets.removeAll { $0.id == set.id }
        // Renumber remaining sets
        exerciseEntry.sets = exerciseEntry.sets.enumerated().map { index, existingSet in
            WorkoutSet(
                setNumber: index + 1,
                weightsAndReps: existingSet.weightsAndReps
            )
        }
    }
}

// Individual set entry row with vertical drop sets
struct SetEntryRow: View {
    @Binding var set: WorkoutSet
    /// Last session's equivalent set, shown as placeholders
    var previousSet: WorkoutSet? = nil
    /// Suggestions are deload values: shown in teal so they're clearly not normal weights
    var isDeloadSuggestion: Bool = false
    @FocusState.Binding var focusedField: Bool

    private var suggestionColor: Color {
        isDeloadSuggestion ? Color.recovery : Color(uiColor: .placeholderText)
    }

    /// Nothing entered for this set yet
    private var isEmpty: Bool {
        !set.weightsAndReps.contains { $0.weight > 0 || $0.reps > 0 }
    }

    /// Last session has values that can fill this set
    private var canFillFromPrevious: Bool {
        isEmpty && (previousSet?.weightsAndReps.contains { $0.weight > 0 || $0.reps > 0 } ?? false)
    }

    private func previousEntry(at index: Int) -> WeightRep? {
        guard let entries = previousSet?.weightsAndReps, index < entries.count else { return nil }
        return entries[index]
    }

    private func weightPlaceholder(at index: Int) -> String {
        guard let weight = previousEntry(at: index)?.weight, weight > 0 else { return "kg" }
        return TempusFormat.weight(weight)
    }

    private func repsPlaceholder(at index: Int) -> String {
        guard let reps = previousEntry(at: index)?.reps, reps > 0 else { return "reps" }
        return "\(reps)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Main set and drop sets
            ForEach(Array($set.weightsAndReps.enumerated()), id: \.element.id) { index, $weightRep in
                HStack(spacing: 8) {
                    // Set label - only show for first entry, indent for drops
                    if index == 0 {
                        Text("Set \(set.setNumber)")
                            .font(.subheadline.bold())
                            .foregroundStyle(.accent)
                            .frame(width: 50, alignment: .leading)
                    } else {
                        HStack(spacing: 4) {
                            Rectangle()
                                .fill(.accent.opacity(0.3))
                                .frame(width: 2, height: 20)
                            Image(systemName: "arrow.turn.down.right")
                                .font(.caption2)
                                .foregroundStyle(.accent.opacity(0.6))
                        }
                        .frame(width: 50, alignment: .leading)
                    }

                    // Weight field
                    TextField("", text: Binding(
                        get: { weightRep.weight == 0 ? "" : TempusFormat.weight(weightRep.weight) },
                        set: { newValue in
                            weightRep.weight = Double(newValue.replacingOccurrences(of: ",", with: ".")) ?? 0
                        }
                    ), prompt: Text(weightPlaceholder(at: index)).foregroundStyle(previousEntry(at: index) != nil ? suggestionColor : Color(uiColor: .placeholderText)))
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField)
                    .frame(width: 60)

                    Image(systemName: "xmark")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    // Reps field
                    TextField("", text: Binding(
                        get: { weightRep.reps == 0 ? "" : "\(weightRep.reps)" },
                        set: { newValue in
                            weightRep.reps = Int(newValue) ?? 0
                        }
                    ), prompt: Text(repsPlaceholder(at: index)).foregroundStyle(previousEntry(at: index) != nil ? suggestionColor : Color(uiColor: .placeholderText)))
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField)
                    .frame(width: 50)

                    // Fill this set with last session's values (shown as placeholders)
                    if index == 0 && canFillFromPrevious {
                        Button {
                            fillFromPrevious()
                        } label: {
                            Image(systemName: "checkmark.circle")
                                .foregroundStyle(isDeloadSuggestion ? Color.recovery : Color.accentColor)
                                .symbolRenderingMode(.hierarchical)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(isDeloadSuggestion ? "Use deload values" : "Use last session's values")
                    }

                    // Delete drop set button (only for drops, not main set)
                    if set.weightsAndReps.count > 1 && index > 0 {
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                removeWeightRep(weightRep)
                            }
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .accessibilityLabel("Remove drop set")
                                .foregroundStyle(.red)
                                .symbolRenderingMode(.hierarchical)
                        }
                        .buttonStyle(.borderless)
                    }

                    Spacer()
                }
            }

            // Add Drop Set Button
            Button {
                addDropSet()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus.circle")
                        .symbolRenderingMode(.hierarchical)
                    Text("Add Drop")
                        .font(.caption)
                }
                .foregroundStyle(.accent)
            }
            .buttonStyle(.borderless)
            .padding(.leading, 50)
        }
    }

    private func addDropSet() {
        HapticManager.shared.trigger(.light)
        set.weightsAndReps.append(WeightRep())
    }

    /// Copies last session's weight/reps (including drop sets) into this set
    private func fillFromPrevious() {
        guard let previousSet else { return }
        HapticManager.shared.trigger(.selection)
        withAnimation(.spring(response: 0.3)) {
            set.weightsAndReps = previousSet.weightsAndReps.map { WeightRep(weight: $0.weight, reps: $0.reps) }
        }
    }

    private func removeWeightRep(_ wr: WeightRep) {
        // Don't allow deleting the last weight/rep entry
        guard set.weightsAndReps.count > 1 else { return }
        HapticManager.shared.trigger(.light)
        set.weightsAndReps.removeAll { $0.id == wr.id }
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
            HStack {
                Text(exercise.name)
                Spacer()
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