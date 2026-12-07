//
//  ExerciseFormView.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI
import SwiftData

struct ExerciseFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var allExercises: [Exercise]
    @Query(sort: \WorkoutEntry.workoutDate, order: .reverse) private var allWorkouts: [WorkoutEntry]

    @State private var name: String = ""
    @State private var exerciseDescription: String = ""
    @State private var muscleGroup: MuscleGroup?
    @State private var tagInput: String = ""
    @State private var tags: [String] = []
    @State private var showingValidationError = false
    @State private var validationMessage = ""
    @State private var showingUnilateralMigrationConfirm = false
    @State private var pendingUnilateralChange: UnilateralChange?
    @State private var showingDeleteConfirmation = false
    @State private var showingArchiveConfirmation = false
    @State private var showingCannotDeleteAlert = false
    @State private var deleteOnDisappear = false
    @State private var saveErrorMessage: String?

    enum UnilateralChange {
        case addingUnilateral
        case removingUnilateral
    }

    let isEditing: Bool
    let exerciseToEdit: Exercise?
    let onExerciseCreated: ((Exercise) -> Void)?

    init(exercise: Exercise? = nil, onExerciseCreated: ((Exercise) -> Void)? = nil) {
        self.isEditing = exercise != nil
        self.exerciseToEdit = exercise
        self.onExerciseCreated = onExerciseCreated

        if let exercise = exercise {
            _name = State(initialValue: exercise.name)
            _exerciseDescription = State(initialValue: exercise.exerciseDescription ?? "")
            _muscleGroup = State(initialValue: MuscleGroup(rawValue: exercise.muscleGroup) ?? .chest)
            _tags = State(initialValue: exercise.tags)
        }
    }

    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && muscleGroup != nil
    }

    private func affectedWorkoutsCount(for exerciseID: UUID) -> Int {
        return allWorkouts.filter { workout in
            workout.exercisesData.contains { $0.exerciseID == exerciseID }
        }.count
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Basic Information") {
                    TextField("Exercise Name", text: $name)
                        .autocorrectionDisabled()

                    TextField("Description (optional)", text: $exerciseDescription, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Classification") {
                    Picker("Muscle Group", selection: $muscleGroup) {
                        Text("Select")
                            .tag(nil as MuscleGroup?)
                        ForEach(MuscleGroup.allCases) { group in
                            Label {
                                Text(group.rawValue)
                            } icon: {
                                Image(systemName: group.icon)
                                    .symbolRenderingMode(.hierarchical)
                                    .foregroundStyle(.accent)
                            }
                            .tag(group as MuscleGroup?)
                        }
                    }
                    .pickerStyle(.menu)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Tags")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        // Display current tags with animations
                        if !tags.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(tags, id: \.self) { tag in
                                        HStack(spacing: 4) {
                                            Text(tag)
                                                .font(.caption)
                                            Button {
                                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                    removeTag(tag)
                                                }
                                            } label: {
                                                Image(systemName: "xmark.circle.fill")
                                                    .accessibilityLabel("Remove tag")
                                                    .font(.caption)
                                                    .symbolRenderingMode(.hierarchical)
                                            }
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.insetBackground, in: Capsule())
                                        .transition(.scale.combined(with: .opacity))
                                    }
                                }
                            }
                        }

                        // Suggested tags (default + custom from user's exercises)
                        let allSuggestedTags = ExerciseTag.getSuggestedTags(from: allExercises)
                        let availableSuggestions = allSuggestedTags.filter { !tags.contains($0) }
                        if !availableSuggestions.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Suggested:")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                FlowLayout(spacing: 8) {
                                    ForEach(availableSuggestions, id: \.self) { tag in
                                        Button {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                addSuggestedTag(tag)
                                            }
                                        } label: {
                                            Text(tag)
                                                .font(.caption)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                        }
                                        .buttonStyle(.bordered)
                                    }
                                }

                                // Helpful tip for unilateral exercises
                                if availableSuggestions.contains(ExerciseTag.unilateral) {
                                    Text("💡 **Unilateral:** Single-limb exercises (dumbbell curls, single-leg presses) for accurate volume tracking")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .padding(.top, 2)
                                }
                            }
                        }

                        // Tag input
                        HStack {
                            TextField("Add custom tag", text: $tagInput)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .onSubmit {
                                    addTag()
                                }

                            if !tagInput.isEmpty {
                                Button("Add") {
                                    addTag()
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }
                }

                if showingValidationError {
                    Section {
                        Text(validationMessage)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Exercise" : "New Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                if isEditing {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Button(role: .destructive) {
                                requestDelete()
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }

                            Button {
                                showingArchiveConfirmation = true
                            } label: {
                                Label("Archive", systemImage: "archivebox")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .accessibilityLabel("More options")
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Create") {
                        saveExercise()
                    }
                    .disabled(!isValid)
                }
            }
            .alert("Unilateral Tag Changed", isPresented: $showingUnilateralMigrationConfirm) {
                Button("Cancel", role: .cancel) {
                    // Revert tag change
                    if let change = pendingUnilateralChange {
                        switch change {
                        case .addingUnilateral:
                            tags.removeAll { $0 == "unilateral" }
                        case .removingUnilateral:
                            tags.append("unilateral")
                        }
                    }
                    pendingUnilateralChange = nil
                }
                Button("Update Past Workouts") {
                    applyChanges(updatePastUnilateral: true)
                }
                Button("Future Workouts Only") {
                    applyChanges(updatePastUnilateral: false)
                }
            } message: {
                if let change = pendingUnilateralChange, let exercise = exerciseToEdit {
                    let count = affectedWorkoutsCount(for: exercise.id)
                    let workoutsText = "\(count) past workout\(count == 1 ? "" : "s")"
                    switch change {
                    case .addingUnilateral:
                        Text("This exercise appears in \(workoutsText). Update them to count the logged weight on both sides (volume doubles)? Logged weights stay exactly as entered.")
                    case .removingUnilateral:
                        Text("This exercise appears in \(workoutsText). Update them to count the logged weight once (volume halves)? Logged weights stay exactly as entered.")
                    }
                }
            }
            .alert("Cannot Delete Exercise", isPresented: $showingCannotDeleteAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Archive Instead") {
                    showingArchiveConfirmation = true
                }
            } message: {
                Text("This exercise is used in your workout history and cannot be deleted. Would you like to archive it instead? Archived exercises are hidden from the library but remain in your workout history.")
            }
            .alert("Delete this exercise?", isPresented: $showingDeleteConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Delete Exercise", role: .destructive) {
                    confirmDelete()
                }
            } message: {
                Text("This action cannot be undone.")
            }
            .alert("Archive this exercise?", isPresented: $showingArchiveConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Archive Exercise", role: .destructive) {
                    confirmArchive()
                }
            } message: {
                Text("This exercise will be hidden from the library but remain in your workout history.")
            }
            .saveErrorAlert(message: $saveErrorMessage)
            .onDisappear(perform: deleteExerciseIfRequested)
        }
    }

    private func addTag() {
        let trimmedTag = tagInput.trimmingCharacters(in: .whitespaces)
        guard !trimmedTag.isEmpty, !tags.contains(trimmedTag) else {
            tagInput = ""
            return
        }
        HapticManager.shared.trigger(.light)
        tags.append(trimmedTag)
        tagInput = ""
    }

    private func addSuggestedTag(_ tag: String) {
        guard !tags.contains(tag) else { return }

        HapticManager.shared.trigger(.light)
        tags.append(tag)
    }

    private func removeTag(_ tag: String) {
        HapticManager.shared.trigger(.light)
        tags.removeAll { $0 == tag }
    }

    private func saveExercise() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)

        // Validate unique name (case-insensitive)
        let isDuplicate = allExercises.contains { exercise in
            exercise.name.lowercased() == trimmedName.lowercased() &&
            exercise.id != exerciseToEdit?.id
        }

        if isDuplicate {
            validationMessage = "An exercise with this name already exists"
            showingValidationError = true
            HapticManager.shared.trigger(.error)
            return
        }

        // Ask how to treat past workouts if the unilateral tag changed
        if isEditing, let exercise = exerciseToEdit {
            let oldIsUnilateral = exercise.tags.contains(ExerciseTag.unilateral)
            let newIsUnilateral = tags.contains(ExerciseTag.unilateral)

            if oldIsUnilateral != newIsUnilateral && affectedWorkoutsCount(for: exercise.id) > 0 {
                pendingUnilateralChange = newIsUnilateral ? .addingUnilateral : .removingUnilateral
                showingUnilateralMigrationConfirm = true
                return
            }
        }

        applyChanges(updatePastUnilateral: false)
    }

    /// Saves the exercise. Renames are always reflected in past workouts; the unilateral
    /// flag on past workouts is only updated when requested. Logged weights are never changed:
    /// for unilateral exercises the weight is per side and volume is doubled at calculation time.
    private func applyChanges(updatePastUnilateral: Bool) {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)

        if let exercise = exerciseToEdit {
            let isUnilateral = tags.contains(ExerciseTag.unilateral)
            let renamed = exercise.name != trimmedName

            if renamed || updatePastUnilateral {
                for workout in allWorkouts where workout.exercisesData.contains(where: { $0.exerciseID == exercise.id }) {
                    workout.exercisesData = workout.exercisesData.map { data in
                        guard data.exerciseID == exercise.id else { return data }
                        return data.updating(
                            exerciseName: trimmedName,
                            isUnilateral: updatePastUnilateral ? isUnilateral : nil
                        )
                    }
                }
            }

            exercise.name = trimmedName
            exercise.exerciseDescription = exerciseDescription.isEmpty ? nil : exerciseDescription
            if let muscleGroup {
                exercise.muscleGroup = muscleGroup.rawValue
            }
            exercise.tags = tags
            exercise.updatedAt = Date()
        } else {
            guard let muscleGroup else { return }
            let newExercise = Exercise(
                name: trimmedName,
                muscleGroup: muscleGroup.rawValue,
                tags: tags,
                exerciseDescription: exerciseDescription.isEmpty ? nil : exerciseDescription
            )
            modelContext.insert(newExercise)
            onExerciseCreated?(newExercise)
        }

        pendingUnilateralChange = nil

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            saveErrorMessage = error.localizedDescription
            HapticManager.shared.trigger(.error)
            return
        }

        WidgetRefresher.reloadAll()
        HapticManager.shared.trigger(.success)
        dismiss()
    }

    private func isExerciseUsed() -> Bool {
        guard let exercise = exerciseToEdit else { return false }
        return affectedWorkoutsCount(for: exercise.id) > 0
    }

    private func requestDelete() {
        if isExerciseUsed() {
            showingCannotDeleteAlert = true
        } else {
            showingDeleteConfirmation = true
        }
    }

    private func confirmDelete() {
        HapticManager.shared.trigger(.warning)
        // Deleted in onDisappear, once the sheet is no longer displaying the exercise
        deleteOnDisappear = true
        dismiss()
    }

    private func deleteExerciseIfRequested() {
        guard deleteOnDisappear, let exercise = exerciseToEdit else { return }
        modelContext.delete(exercise)
        modelContext.saveOrRollback()
    }

    private func confirmArchive() {
        guard let exercise = exerciseToEdit else { return }
        exercise.isArchived = true
        exercise.updatedAt = Date()
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            saveErrorMessage = error.localizedDescription
            HapticManager.shared.trigger(.error)
            return
        }
        HapticManager.shared.trigger(.success)
        dismiss()
    }
}

#Preview {
    ExerciseFormView()
        .modelContainer(for: [Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])
}
