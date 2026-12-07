//
//  WorkoutEditView.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI
import SwiftData

struct WorkoutEditView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var allExercises: [Exercise]

    let workout: WorkoutEntry

    @State private var workoutName: String
    @State private var workoutDate: Date
    @State private var workoutExercises: [WorkoutExerciseEntry]
    @State private var workoutNotes: String
    @State private var showingExercisePicker = false
    @State private var showingDeleteConfirmation = false
    @State private var showingSaveAsRoutine = false
    @State private var showingReorderSheet = false
    @State private var selectedExerciseForHistory: Exercise?
    @State private var showingDiscardConfirmation = false
    @State private var saveErrorMessage: String?
    @State private var deleteOnDisappear = false
    @State private var previousWorkoutData: [UUID: WorkoutExerciseData] = [:]
    @FocusState private var focusedField: Bool

    /// True if anything differs from what's saved
    private var hasUnsavedChanges: Bool {
        workoutName != workout.workoutName
            || workoutDate != workout.workoutDate
            || workoutNotes != (workout.notes ?? "")
            || workoutExercises.map { $0.toData() }.contentSignature != workout.exercisesData.contentSignature
    }

    /// Most recent data for each exercise from workouts before this one
    private func loadPreviousWorkoutData(before date: Date) -> [UUID: WorkoutExerciseData] {
        let workoutID = workout.id
        let descriptor = FetchDescriptor<WorkoutEntry>(
            predicate: #Predicate { $0.workoutDate < date && $0.id != workoutID },
            sortBy: [SortDescriptor(\.workoutDate, order: .reverse)]
        )
        let workouts = (try? modelContext.fetch(descriptor)) ?? []
        var result: [UUID: WorkoutExerciseData] = [:]
        for otherWorkout in workouts {
            for exerciseData in otherWorkout.exercisesData where result[exerciseData.exerciseID] == nil {
                result[exerciseData.exerciseID] = exerciseData
            }
        }
        return result
    }

    init(workout: WorkoutEntry) {
        self.workout = workout
        _workoutName = State(initialValue: workout.workoutName)
        _workoutDate = State(initialValue: workout.workoutDate)
        _workoutNotes = State(initialValue: workout.notes ?? "")

        // Convert WorkoutExerciseData to WorkoutExerciseEntry for editing
        let entries = workout.exercisesData.map { data in
            WorkoutExerciseEntry(from: data)
        }
        _workoutExercises = State(initialValue: entries)
    }

    /// Save needs at least one exercise and a name
    private var canSave: Bool {
        !workoutExercises.isEmpty && !workoutName.isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                // Header Section - Workout Name and Date
                Section {
                    TextField("Workout Name", text: $workoutName)
                        .font(.title2.bold())

                    DatePicker("Date", selection: $workoutDate, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "en_GB"))
                } header: {
                    Text("Workout Details")
                }

                // Exercises Section
                if !workoutExercises.isEmpty {
                    ForEach($workoutExercises) { $exerciseEntry in
                        Section {
                            ExerciseEntryView(
                                exerciseEntry: $exerciseEntry,
                                previousData: previousWorkoutData[exerciseEntry.exerciseID],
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
                                    removeExercise(exerciseEntry)
                                } label: {
                                    Image(systemName: "trash")
                                        .accessibilityLabel("Remove exercise")
                                        .font(.caption)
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
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Edit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasUnsavedChanges {
                            showingDiscardConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                    .confirmationDialog("Discard your changes?", isPresented: $showingDiscardConfirmation, titleVisibility: .visible) {
                        Button("Discard Changes", role: .destructive) {
                            dismiss()
                        }
                        Button("Keep Editing", role: .cancel) {}
                    }
                }

                ToolbarItem(placement: .automatic) {
                    Menu {
                        Button {
                            showingReorderSheet = true
                        } label: {
                            Label("Reorder Exercises", systemImage: "line.3.horizontal")
                        }
                        .disabled(workoutExercises.count < 2)

                        Button {
                            showingSaveAsRoutine = true
                        } label: {
                            Label("Save as Routine", systemImage: "arrow.triangle.2.circlepath")
                        }

                        Divider()

                        Button(role: .destructive) {
                            showingDeleteConfirmation = true
                        } label: {
                            Label("Delete Workout", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .accessibilityLabel("More options")
                    }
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
                        saveWorkout()
                    }
                    .buttonStyle(.glassProminent)
                    // Prominent glass doesn't dim when disabled, so grey it out explicitly
                    .tint(canSave ? Color.accentColor : Color(uiColor: .systemGray3))
                    .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showingExercisePicker) {
                ExercisePickerView(selectedExercises: $workoutExercises, routine: workout.routine)
            }
            .sheet(isPresented: $showingSaveAsRoutine) {
                SaveWorkoutAsTemplateView(workoutExercises: workoutExercises, defaultName: workoutName)
            }
            .sheet(isPresented: $showingReorderSheet) {
                WorkoutExerciseReorderView(exercises: $workoutExercises)
            }
            .sheet(item: $selectedExerciseForHistory) { exercise in
                ExerciseHistoryView(exercise: exercise, excludingWorkoutID: workout.id)
            }
            .confirmationDialog("Delete this workout?", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
                Button("Delete Workout", role: .destructive) {
                    deleteWorkout()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This action cannot be undone.")
            }
            .saveErrorAlert(message: $saveErrorMessage)
            .task(id: workoutDate) {
                previousWorkoutData = loadPreviousWorkoutData(before: workoutDate)
            }
            .onDisappear(perform: deleteWorkoutIfRequested)
        }
    }

    private func removeExercise(_ exercise: WorkoutExerciseEntry) {
        HapticManager.shared.trigger(.light)
        workoutExercises.removeAll { $0.id == exercise.id }
    }


    private func saveWorkout() {
        // Convert WorkoutExerciseEntry back to WorkoutExerciseData
        // Look up current exercise to get latest isUnilateral status from tags
        let exercisesData = workoutExercises.map { entry in
            // Try to find the exercise in the current library
            let exercise = allExercises.first { $0.id == entry.exerciseID }
            let isUnilateral = exercise?.tags.contains(ExerciseTag.unilateral) ?? entry.isUnilateral

            return WorkoutExerciseData(
                exerciseID: entry.exerciseID,
                exerciseName: entry.exerciseName,
                isUnilateral: isUnilateral,
                sets: entry.sets,
                notes: entry.notes
            )
        }

        // Update the existing workout
        workout.workoutName = workoutName
        workout.workoutDate = workoutDate
        workout.exercisesData = exercisesData
        workout.notes = workoutNotes.isEmpty ? nil : workoutNotes

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            saveErrorMessage = error.localizedDescription
            HapticManager.shared.trigger(.error)
            return
        }

        HapticManager.shared.trigger(.success)
        WidgetRefresher.reloadAll()
        dismiss()
    }

    private func deleteWorkout() {
        HapticManager.shared.trigger(.warning)
        // Deleted in onDisappear, once this screen is no longer displaying the workout
        deleteOnDisappear = true
        dismiss()
    }

    private func deleteWorkoutIfRequested() {
        guard deleteOnDisappear else { return }
        modelContext.delete(workout)
        modelContext.saveOrRollback()
        WidgetRefresher.reloadAll()
    }
}

private extension Array where Element == WorkoutExerciseData {
    /// Content-only description (ignores generated IDs) used to detect edits
    var contentSignature: String {
        map { exercise in
            let sets = exercise.sets
                .map { $0.weightsAndReps.map { "\($0.weight)x\($0.reps)" }.joined(separator: ",") }
                .joined(separator: ";")
            return "\(exercise.exerciseID)|\(exercise.notes ?? "")|\(sets)"
        }
        .joined(separator: "\n")
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: WorkoutEntry.self, configurations: config)

    let workout = WorkoutEntry(
        name: "Test Workout",
        date: Date(),
        exercisesData: [
            WorkoutExerciseData(
                exerciseID: UUID(),
                exerciseName: "Bench Press",
                sets: [
                    WorkoutSet(setNumber: 1, weightsAndReps: [WeightRep(weight: 60, reps: 10)]),
                    WorkoutSet(setNumber: 2, weightsAndReps: [WeightRep(weight: 65, reps: 8)])
                ]
            )
        ]
    )
    container.mainContext.insert(workout)

    return WorkoutEditView(workout: workout)
        .modelContainer(container)
}