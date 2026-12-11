//
//  SettingsView.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var workouts: [WorkoutEntry]
    @Query private var exercises: [Exercise]
    @Query private var routines: [WorkoutRoutine]
    @Environment(ThemeManager.self) private var themeManager
    @AppStorage("userName") private var userName: String = ""
    @AppStorage(SharedDefaultsKey.weeklyWorkoutGoal, store: .shared) private var weeklyWorkoutGoal: Int = 3
    @AppStorage(DeloadKey.weeks) private var deloadWeeksRaw: String = ""
    @AppStorage(RoutineArchive.key) private var archivedRoutinesRaw: String = ""
    @AppStorage(DeloadKey.weightPercent) private var deloadWeightPercent: Int = DeloadService.defaultWeightPercent
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = true
    @Environment(\.dismiss) private var dismiss

    @State private var exportItem: ExportItem?
    @State private var showingResetConfirmation = false
    @State private var showingExportError = false
    @State private var exportErrorMessage = ""
    @State private var showingSampleDataLoaded = false
    @State private var showingDataCleared = false
    @State private var showingImportPicker = false
    @State private var showingImportConfirmation = false
    @State private var importData: ExportData?
    @State private var showingImportSuccess = false
    @State private var showingImportError = false
    @State private var importErrorMessage = ""

    var body: some View {
        NavigationStack {
            List {
                // Appearance Section
                Section("Appearance") {
                    Picker(selection: Bindable(themeManager).theme) {
                        ForEach(AppTheme.allCases) { theme in
                            Text(theme.title).tag(theme)
                        }
                    } label: {
                        SettingsLabel("Theme", systemImage: "circle.lefthalf.filled", color: .indigo)
                    }
                }

                // Goals Section
                Section {
                    Picker(selection: $weeklyWorkoutGoal) {
                        ForEach(1...7, id: \.self) { number in
                            Text("\(number) workout\(number == 1 ? "" : "s")").tag(number)
                        }
                    } label: {
                        SettingsLabel("Weekly Workout Goal", systemImage: "target", color: .accentColor)
                    }
                    .onChange(of: weeklyWorkoutGoal) {
                        WidgetRefresher.reloadAll()
                    }
                } header: {
                    Text("Goals")
                } footer: {
                    Text("Set your target number of workouts per week to help you stay consistent.")
                }

                // Deload Section
                Section {
                    Toggle(isOn: Binding(
                        get: { DeloadService.isDeloadWeek(Date(), raw: deloadWeeksRaw) },
                        set: { isDeload in
                            HapticManager.shared.trigger(.selection)
                            deloadWeeksRaw = DeloadService.settingDeload(isDeload, forWeekOf: Date(), raw: deloadWeeksRaw)
                        }
                    )) {
                        SettingsLabel("Deload This Week", systemImage: "arrow.down.right", color: .recovery)
                    }

                    Picker(selection: $deloadWeightPercent) {
                        ForEach(DeloadService.weightPercentOptions, id: \.self) { percent in
                            Text("\(percent)%").tag(percent)
                        }
                    } label: {
                        SettingsLabel("Deload Weight", systemImage: "scalemass", color: .recovery)
                    }
                } header: {
                    Text("Deload")
                } footer: {
                    Text(deloadFooter)
                }

                // Data Section
                Section("Data") {
                    Button {
                        showingImportPicker = true
                    } label: {
                        SettingsLabel("Import Data", systemImage: "square.and.arrow.down", color: .blue)
                    }

                    Button {
                        exportAllData()
                    } label: {
                        SettingsLabel("Export All Data", systemImage: "square.and.arrow.up", color: .blue)
                    }

                    HStack {
                        Text("Workouts")
                        Spacer()
                        Text("\(workouts.count)")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("Exercises")
                        Spacer()
                        Text("\(exercises.count)")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("Routines")
                        Spacer()
                        Text("\(routines.count)")
                            .foregroundStyle(.secondary)
                    }
                }

                // Danger Zone Section
                Section {
                    Button(role: .destructive) {
                        showingResetConfirmation = true
                    } label: {
                        SettingsLabel("Reset App to Default", systemImage: "exclamationmark.triangle.fill", color: .red, titleColor: .red)
                    }
                } header: {
                    Text("Danger Zone")
                } footer: {
                    Text("This will delete all workouts, exercises, routines, and reset all settings. This action cannot be undone.")
                        .foregroundStyle(.secondary)
                }

                #if DEVELOPMENT
                // Developer Section (Development scheme only)
                Section {
                    Button {
                        SampleDataManager.loadSampleData(into: modelContext)
                        HapticManager.shared.trigger(.success)
                        showingSampleDataLoaded = true
                    } label: {
                        Label("Load Sample Data", systemImage: "tray.and.arrow.down.fill")
                    }

                    Button(role: .destructive) {
                        SampleDataManager.clearAllData(from: modelContext)
                        HapticManager.shared.trigger(.success)
                        showingDataCleared = true
                    } label: {
                        Label("Clear Dev Data", systemImage: "trash.fill")
                    }
                } header: {
                    Text("Developer")
                } footer: {
                    Text("🧪 DEVELOPMENT BUILD: These options are only available in the Tempus Dev scheme and won't appear in production builds.")
                        .foregroundStyle(.accent)
                }
                #endif

                // About Section
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Self.appVersion)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) {
                        dismiss()
                    }
                }
            }
            .sheet(item: $exportItem) { item in
                ShareSheet(items: [item.url])
                    .presentationDetents([.medium, .large])
            }
            .fileImporter(
                isPresented: $showingImportPicker,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleImportFile(result: result)
            }
            .alert("Export Error", isPresented: $showingExportError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(exportErrorMessage)
            }
            .alert("Import Data?", isPresented: $showingImportConfirmation) {
                Button("Cancel", role: .cancel) {
                    importData = nil
                }
                Button("Import", role: .destructive) {
                    performImport()
                }
            } message: {
                if let data = importData {
                    Text("This will replace ALL your current data with the imported data.\n\nImporting: \(data.metadata.totalWorkouts) workouts, \(data.metadata.totalExercises) exercises, \(data.metadata.totalRoutines) routines.\n\nThis action cannot be undone.")
                }
            }
            .alert("Import Successful!", isPresented: $showingImportSuccess) {
                Button("OK", role: .cancel) { }
            } message: {
                if let data = importData {
                    Text("Successfully imported \(data.metadata.totalWorkouts) workouts, \(data.metadata.totalExercises) exercises, and \(data.metadata.totalRoutines) routines.")
                }
            }
            .alert("Import Error", isPresented: $showingImportError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(importErrorMessage)
            }
            .alert("Reset App to Default?", isPresented: $showingResetConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Reset App", role: .destructive) {
                    resetAppToDefault()
                }
            } message: {
                Text("This will permanently delete all your workouts, exercises, routines, and settings. You will need to go through onboarding again. This action cannot be undone.")
            }
            #if DEVELOPMENT
            .alert("Sample Data Loaded!", isPresented: $showingSampleDataLoaded) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Successfully loaded 17 exercises, 3 routines, and 7 workouts. Check the Workouts and Exercises tabs to see them!")
            }
            .alert("Data Cleared!", isPresented: $showingDataCleared) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("All exercises, routines, and workouts have been deleted from the development database.")
            }
            #endif
        }
    }

    private func exportAllData() {
        // Calculate date range from workouts
        let sortedWorkouts = workouts.sorted { $0.workoutDate < $1.workoutDate }
        let dateRange: ExportDateRange? = {
            guard let earliest = sortedWorkouts.first?.workoutDate,
                  let latest = sortedWorkouts.last?.workoutDate else {
                return nil
            }
            return ExportDateRange(earliest: earliest, latest: latest)
        }()

        // Create metadata
        let metadata = ExportMetadata(
            exportDate: Date(),
            appVersion: Self.appVersion,
            totalWorkouts: workouts.count,
            totalExercises: exercises.count,
            totalRoutines: routines.count,
            dateRange: dateRange
        )

        // Create user settings
        let userSettings = ExportUserSettings(
            userName: userName,
            weeklyWorkoutGoal: weeklyWorkoutGoal,
            deloadWeeks: DeloadService.weekKeys(from: deloadWeeksRaw).sorted(),
            deloadWeightPercent: deloadWeightPercent,
            archivedRoutineIDs: RoutineArchive.ids(from: archivedRoutinesRaw).sorted()
        )

        let exportModel = ExportData(
            version: "1.1.0",
            userSettings: userSettings,
            metadata: metadata,
            workouts: workouts.map { workout in
                ExportWorkout(
                    id: workout.id.uuidString,
                    routineID: workout.routine?.id.uuidString,
                    name: workout.workoutName,
                    date: workout.workoutDate,
                    notes: workout.notes,
                    createdAt: workout.createdAt,
                    durationSeconds: WorkoutDurationStore.duration(for: workout.id),
                    exercises: workout.exercisesData.map { exerciseData in
                        // Look up muscle group from Exercise database using exerciseID
                        let muscleGroup = exercises.first(where: { $0.id == exerciseData.exerciseID })?.muscleGroup

                        return ExportExercise(
                            exerciseID: exerciseData.exerciseID.uuidString,
                            name: exerciseData.exerciseName,
                            muscleGroup: muscleGroup,
                            isUnilateral: exerciseData.isUnilateral,
                            sets: exerciseData.sets.map { set in
                                ExportSet(
                                    setNumber: set.setNumber,
                                    weightsAndReps: set.weightsAndReps.map { wr in
                                        ExportWeightRep(weight: wr.weight, reps: wr.reps)
                                    }
                                )
                            },
                            notes: exerciseData.notes
                        )
                    }
                )
            },
            exercises: exercises.map { exercise in
                ExportExerciseDefinition(
                    id: exercise.id.uuidString,
                    name: exercise.name,
                    description: exercise.exerciseDescription,
                    muscleGroup: exercise.muscleGroup,
                    tags: exercise.tags,
                    imageURL: exercise.imageURL,
                    isArchived: exercise.isArchived,
                    createdAt: exercise.createdAt,
                    updatedAt: exercise.updatedAt
                )
            },
            routines: routines.map { routine in
                ExportRoutine(
                    id: routine.id.uuidString,
                    name: routine.name,
                    description: routine.routineDescription,
                    emoji: routine.emoji,
                    exerciseIDs: routine.orderedExerciseIDs.map(\.uuidString),
                    createdAt: routine.createdAt,
                    updatedAt: routine.updatedAt
                )
            },
            exportDate: Date()
        )

        do {
            // Encode to JSON
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(exportModel)

            // Create filename with date
            let dateFormatter = DateFormatter()
            dateFormatter.locale = Locale(identifier: "en_GB")
            dateFormatter.dateFormat = "yyyy-MM-dd"
            let dateString = dateFormatter.string(from: Date())
            let filename = "tempus-export-\(dateString).json"

            // Write to temporary file
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(filename)

            try data.write(to: tempURL)

            // Trigger success haptic and show share sheet
            HapticManager.shared.trigger(.success)
            exportItem = ExportItem(url: tempURL)
        } catch {
            // Show error to user
            exportErrorMessage = "Failed to export data: \(error.localizedDescription)"
            showingExportError = true
            HapticManager.shared.trigger(.error)
        }
    }

    private func handleImportFile(result: Result<[URL], Error>) {
        do {
            let fileURL = try result.get().first
            guard let fileURL = fileURL else {
                importErrorMessage = "No file selected"
                showingImportError = true
                return
            }

            // Start accessing security-scoped resource
            guard fileURL.startAccessingSecurityScopedResource() else {
                importErrorMessage = "Permission denied. Unable to access the file."
                showingImportError = true
                return
            }

            defer {
                fileURL.stopAccessingSecurityScopedResource()
            }

            // Read and decode JSON
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let exportData = try decoder.decode(ExportData.self, from: data)

            // Store data and show confirmation
            importData = exportData
            showingImportConfirmation = true
        } catch {
            importErrorMessage = "Failed to read import file: \(error.localizedDescription)"
            showingImportError = true
            HapticManager.shared.trigger(.error)
        }
    }

    private func performImport() {
        guard let data = importData else { return }

        // Step 1: Validate and convert the whole file BEFORE touching existing data,
        // so a malformed file can never leave the app half-imported or empty.
        let imported: ImportedData
        do {
            imported = try ImportedData(from: data)
        } catch {
            importErrorMessage = "Import failed: \(error.localizedDescription)\n\nYour existing data has not been changed."
            showingImportError = true
            HapticManager.shared.trigger(.error)
            return
        }

        HapticManager.shared.trigger(.warning)

        // Step 2: Replace existing data
        workouts.forEach { modelContext.delete($0) }
        routines.forEach { modelContext.delete($0) }
        exercises.forEach { modelContext.delete($0) }

        var exerciseMap: [UUID: Exercise] = [:]
        for exercise in imported.exercises {
            modelContext.insert(exercise)
            exerciseMap[exercise.id] = exercise
        }

        var routineMap: [UUID: WorkoutRoutine] = [:]
        for (routine, exerciseIDs) in imported.routines {
            let updatedAt = routine.updatedAt
            routine.setExercises(exerciseIDs.compactMap { exerciseMap[$0] })
            routine.updatedAt = updatedAt
            modelContext.insert(routine)
            routineMap[routine.id] = routine
        }

        for (workout, routineID) in imported.workouts {
            workout.routine = routineID.flatMap { routineMap[$0] }
            modelContext.insert(workout)
        }

        // Step 3: Save, or roll back so nothing is lost if saving fails
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            importErrorMessage = "Import failed: \(error.localizedDescription)\n\nYour existing data has not been changed."
            showingImportError = true
            HapticManager.shared.trigger(.error)
            return
        }

        userName = data.userSettings.userName
        weeklyWorkoutGoal = data.userSettings.weeklyWorkoutGoal
        if let archivedIDs = data.userSettings.archivedRoutineIDs {
            archivedRoutinesRaw = RoutineArchive.rawValue(from: Set(archivedIDs))
        }
        if let weeks = data.userSettings.deloadWeeks {
            deloadWeeksRaw = DeloadService.rawValue(from: Set(weeks))
        }
        if let percent = data.userSettings.deloadWeightPercent {
            deloadWeightPercent = percent
        }

        WidgetRefresher.reloadAll()
        HapticManager.shared.trigger(.success)
        showingImportSuccess = true
    }

    private func resetAppToDefault() {
        HapticManager.shared.trigger(.warning)

        // Delete all workouts
        for workout in workouts {
            modelContext.delete(workout)
        }

        // Delete all routines
        for routine in routines {
            modelContext.delete(routine)
        }

        // Delete all exercises
        for exercise in exercises {
            modelContext.delete(exercise)
        }

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            importErrorMessage = "Reset failed: \(error.localizedDescription)"
            showingImportError = true
            HapticManager.shared.trigger(.error)
            return
        }
        WidgetRefresher.reloadAll()

        // Reset user preferences (but keep theme preference)
        userName = ""
        weeklyWorkoutGoal = 3
        hasCompletedOnboarding = false
        deloadWeeksRaw = ""
        archivedRoutinesRaw = ""
        deloadWeightPercent = DeloadService.defaultWeightPercent

        // Trigger success haptic
        HapticManager.shared.trigger(.success)
    }
}

extension SettingsView {
    /// Explains deloads and shows when the last one was
    var deloadFooter: String {
        let explanation = "A deload week suggests ~\(deloadWeightPercent)% of your last normal weights and about half the sets, to recover from accumulated fatigue. A deload icon appears beside the streak on the Workouts tab after \(DeloadService.weeksBeforeSuggestion) weeks without one."
        guard let last = DeloadService.lastDeloadWeek(raw: deloadWeeksRaw) else {
            return explanation + "\n\nNo deloads yet."
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d MMM yyyy"
        return explanation + "\n\nLast deload: week of \(formatter.string(from: last))."
    }

    /// Marketing version and build number from the app bundle, e.g. "1.0.2 (8)"
    static var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }
}

// MARK: - Import Conversion

enum ImportError: LocalizedError {
    case invalidID(String, context: String)

    var errorDescription: String? {
        switch self {
        case .invalidID(let id, let context):
            "The file contains an invalid ID '\(id)' (\(context))."
        }
    }
}

/// Fully validated import, built from an `ExportData` file without touching the database
struct ImportedData {
    let exercises: [Exercise]
    let routines: [(routine: WorkoutRoutine, exerciseIDs: [UUID])]
    let workouts: [(workout: WorkoutEntry, routineID: UUID?)]

    init(from data: ExportData) throws {
        func uuid(_ string: String, _ context: String) throws -> UUID {
            guard let id = UUID(uuidString: string) else { throw ImportError.invalidID(string, context: context) }
            return id
        }

        exercises = try data.exercises.map { item in
            let exercise = Exercise(
                name: item.name,
                muscleGroup: item.muscleGroup,
                tags: item.tags,
                exerciseDescription: item.description,
                imageURL: item.imageURL
            )
            exercise.id = try uuid(item.id, "exercise '\(item.name)'")
            exercise.isArchived = item.isArchived
            exercise.createdAt = item.createdAt
            exercise.updatedAt = item.updatedAt
            return exercise
        }

        routines = try data.routines.map { item in
            let routine = WorkoutRoutine(name: item.name, routineDescription: item.description, emoji: item.emoji)
            routine.id = try uuid(item.id, "routine '\(item.name)'")
            routine.createdAt = item.createdAt
            routine.updatedAt = item.updatedAt
            let exerciseIDs = try item.exerciseIDs.map { try uuid($0, "routine '\(item.name)'") }
            return (routine, exerciseIDs)
        }

        workouts = try data.workouts.map { item in
            let exercisesData = try item.exercises.map { exercise in
                WorkoutExerciseData(
                    exerciseID: try uuid(exercise.exerciseID, "workout '\(item.name)'"),
                    exerciseName: exercise.name,
                    isUnilateral: exercise.isUnilateral,
                    sets: exercise.sets.map { set in
                        WorkoutSet(
                            setNumber: set.setNumber,
                            weightsAndReps: set.weightsAndReps.map { WeightRep(weight: $0.weight, reps: $0.reps) }
                        )
                    },
                    notes: exercise.notes
                )
            }
            let workout = WorkoutEntry(name: item.name, date: item.date, exercisesData: exercisesData, notes: item.notes)
            workout.id = try uuid(item.id, "workout '\(item.name)'")
            workout.createdAt = item.createdAt
            WorkoutDurationStore.setDuration(item.durationSeconds, for: workout.id)
            let routineID = try item.routineID.map { try uuid($0, "workout '\(item.name)'") }
            return (workout, routineID)
        }
    }
}

// MARK: - Export Data Models

struct ExportData: Codable, Sendable {
    let version: String
    let userSettings: ExportUserSettings
    let metadata: ExportMetadata
    let workouts: [ExportWorkout]
    let exercises: [ExportExerciseDefinition]
    let routines: [ExportRoutine]
    let exportDate: Date
}

struct ExportUserSettings: Codable, Sendable {
    let userName: String
    let weeklyWorkoutGoal: Int
    /// Week-start dates ("yyyy-MM-dd") marked as deload weeks. Optional for older exports.
    var deloadWeeks: [String]? = nil
    var deloadWeightPercent: Int? = nil
    /// Routines hidden from the start pickers. Optional for older exports.
    var archivedRoutineIDs: [String]? = nil
}

struct ExportMetadata: Codable, Sendable {
    let exportDate: Date
    let appVersion: String
    let totalWorkouts: Int
    let totalExercises: Int
    let totalRoutines: Int
    let dateRange: ExportDateRange?
}

struct ExportDateRange: Codable, Sendable {
    let earliest: Date
    let latest: Date
}

struct ExportWorkout: Codable, Sendable {
    let id: String
    let routineID: String?
    let name: String
    let date: Date
    let notes: String?
    let createdAt: Date
    /// Optional so older exports still import
    var durationSeconds: Double? = nil
    let exercises: [ExportExercise]
}

struct ExportExercise: Codable, Sendable {
    let exerciseID: String
    let name: String
    let muscleGroup: String?
    let isUnilateral: Bool
    let sets: [ExportSet]
    let notes: String?
}

struct ExportSet: Codable, Sendable {
    let setNumber: Int
    let weightsAndReps: [ExportWeightRep]
}

struct ExportWeightRep: Codable, Sendable {
    let weight: Double
    let reps: Int
}

struct ExportExerciseDefinition: Codable, Sendable {
    let id: String
    let name: String
    let description: String?
    let muscleGroup: String
    let tags: [String]
    let imageURL: String?
    let isArchived: Bool
    let createdAt: Date
    let updatedAt: Date
}

struct ExportRoutine: Codable, Sendable {
    let id: String
    let name: String
    let description: String?
    let emoji: String?
    let exerciseIDs: [String]
    let createdAt: Date
    let updatedAt: Date
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    @Environment(\.colorScheme) var colorScheme

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)

        // Sync SwiftUI colorScheme with UIKit interface style
        controller.overrideUserInterfaceStyle = colorScheme == .dark ? .dark : .light

        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // Update interface style when color scheme changes
        uiViewController.overrideUserInterfaceStyle = colorScheme == .dark ? .dark : .light
    }
}

// MARK: - Export Item

struct ExportItem: Identifiable {
    let id = UUID()
    let url: URL
}

#Preview {
    SettingsView()
        .environment(ThemeManager())
        .modelContainer(for: [Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])
}

/// Settings.app-style row label: white glyph on a tinted rounded square
struct SettingsLabel: View {
    let title: String
    let systemImage: String
    let color: Color
    var titleColor: Color = .primary

    init(_ title: String, systemImage: String, color: Color, titleColor: Color = .primary) {
        self.title = title
        self.systemImage = systemImage
        self.color = color
        self.titleColor = titleColor
    }

    var body: some View {
        Label {
            Text(title)
                .foregroundStyle(titleColor)
        } icon: {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 29, height: 29)
                .background(color, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
    }
}
