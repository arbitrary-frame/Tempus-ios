//
//  WorkoutSuggestionService.swift
//  Tempus
//
//  Suggestions based on workout history: where to insert new exercises,
//  what's been added to (or skipped from) a routine recently, and which
//  exercises are most relevant to the workout in progress.
//

import Foundation

/// An exercise suggested (or flagged) for a routine, based on its recent sessions
struct RoutineSuggestion: Identifiable, Equatable {
    let exerciseID: UUID
    let exerciseName: String
    /// Number of recent sessions of the routine that included this exercise
    let sessionsDone: Int
    /// Number of recent sessions of the routine that were looked at
    let sessionsConsidered: Int

    var id: UUID { exerciseID }

    /// e.g. "4 of last 5"
    var frequencyText: String {
        "\(sessionsDone) of last \(sessionsConsidered)"
    }
}

/// How a logged workout differs from the routine it was started from
struct RoutineChanges: Equatable {
    /// Exercise IDs in the order they were logged: the routine's new contents if updated
    let loggedOrder: [UUID]
    let addedNames: [String]
    let removedNames: [String]
    let isReordered: Bool

    /// e.g. "Add: Calf Raise\nRemove: Leg Extension\nNew exercise order"
    var summary: String {
        var lines: [String] = []
        if !addedNames.isEmpty { lines.append("Add: \(addedNames.joined(separator: ", "))") }
        if !removedNames.isEmpty { lines.append("Remove: \(removedNames.joined(separator: ", "))") }
        if isReordered { lines.append("New exercise order") }
        return lines.joined(separator: "\n")
    }
}

enum WorkoutSuggestionService {

    // MARK: - Tuning

    /// How many recent sessions of a routine to look at
    static let lookbackSessions = 5
    /// Ignore sessions older than this
    static let lookbackWeeks = 8
    /// An exercise added outside the routine in at least this many recent sessions is suggested
    static let minimumSessionsForSuggestion = 2
    /// Need at least this many recent sessions before flagging a routine exercise as skipped
    static let minimumSessionsForSkipped = 3
    /// Maximum suggestions shown in the routine banner
    static let maximumRoutineSuggestions = 3
    /// Maximum suggestions shown in the exercise picker
    static let maximumPickerSuggestions = 6
    /// History window for "frequently done" picker suggestions
    static let pickerHistoryDays = 90

    // MARK: - Recent Routine Sessions

    /// Recent workouts started from `routine`, newest first
    static func recentSessions(
        of routine: WorkoutRoutine,
        excluding workoutID: UUID? = nil,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> [WorkoutEntry] {
        let cutoff = calendar.date(byAdding: .weekOfYear, value: -lookbackWeeks, to: now) ?? .distantPast
        return Array(
            (routine.workouts ?? [])
                .filter { $0.workoutDate >= cutoff && $0.workoutDate <= now && $0.id != workoutID }
                .sorted { $0.workoutDate > $1.workoutDate }
                .prefix(lookbackSessions)
        )
    }

    // MARK: - Routine Suggestions

    /// Exercises not in the routine that were added in at least
    /// `minimumSessionsForSuggestion` of its recent sessions, most frequent first
    static func addedExercises(
        for routine: WorkoutRoutine,
        sessions: [WorkoutEntry],
        exercises: [Exercise]
    ) -> [RoutineSuggestion] {
        let routineIDs = Set(routine.orderedExerciseIDs)
        let library = activeLibrary(exercises)

        var counts: [UUID: Int] = [:]
        var lastSeen: [UUID: Date] = [:]
        for session in sessions {
            for exerciseID in loggedExerciseIDs(in: session) where !routineIDs.contains(exerciseID) {
                counts[exerciseID, default: 0] += 1
                lastSeen[exerciseID] = max(lastSeen[exerciseID] ?? .distantPast, session.workoutDate)
            }
        }

        return counts
            .filter { $0.value >= minimumSessionsForSuggestion && library[$0.key] != nil }
            .sorted {
                $0.value != $1.value
                    ? $0.value > $1.value
                    : (lastSeen[$0.key] ?? .distantPast) > (lastSeen[$1.key] ?? .distantPast)
            }
            .prefix(maximumRoutineSuggestions)
            .compactMap { exerciseID, count in
                library[exerciseID].map {
                    RoutineSuggestion(
                        exerciseID: exerciseID,
                        exerciseName: $0.name,
                        sessionsDone: count,
                        sessionsConsidered: sessions.count
                    )
                }
            }
    }

    /// Routine exercises that weren't logged in any of its recent sessions.
    /// Only sessions since the routine was last edited count (so a newly added exercise
    /// isn't flagged straight away), and at least `minimumSessionsForSkipped` are needed.
    static func skippedExercises(for routine: WorkoutRoutine, sessions: [WorkoutEntry]) -> [RoutineSuggestion] {
        let sessions = sessions.filter { $0.createdAt >= routine.updatedAt }
        guard sessions.count >= minimumSessionsForSkipped else { return [] }

        let doneIDs = sessions.reduce(into: Set<UUID>()) { $0.formUnion(loggedExerciseIDs(in: $1)) }
        return routine.orderedExercises
            .filter { !doneIDs.contains($0.id) }
            .map {
                RoutineSuggestion(
                    exerciseID: $0.id,
                    exerciseName: $0.name,
                    sessionsDone: 0,
                    sessionsConsidered: sessions.count
                )
            }
    }

    // MARK: - Insertion Position

    /// Where a newly added exercise should go: straight after the last exercise
    /// with logged weight or reps, or at the top if nothing has been logged yet.
    static func nextExerciseIndex(in entries: [WorkoutExerciseEntry]) -> Int {
        entries.lastIndex(where: \.hasLoggedData).map { $0 + 1 } ?? 0
    }

    /// Where `exerciseID` usually sits relative to `orderedIDs`, based on recent sessions:
    /// the index just after the exercise it most recently followed. Returns nil if unknown.
    static func usualIndex(for exerciseID: UUID, in orderedIDs: [UUID], basedOn sessions: [WorkoutEntry]) -> Int? {
        for session in sessions {
            let sessionIDs = session.exercisesData.map(\.exerciseID)
            guard let position = sessionIDs.firstIndex(of: exerciseID) else { continue }

            if position == 0 { return 0 }
            for predecessor in sessionIDs[..<position].reversed() {
                if let index = orderedIDs.firstIndex(of: predecessor) {
                    return index + 1
                }
            }
        }
        return nil
    }

    /// Insertion index for a suggested exercise in the workout in progress:
    /// where it's usually done, but never before what's already been logged.
    static func suggestedInsertionIndex(
        for exerciseID: UUID,
        in entries: [WorkoutExerciseEntry],
        basedOn sessions: [WorkoutEntry]
    ) -> Int {
        let next = nextExerciseIndex(in: entries)
        guard let usual = usualIndex(for: exerciseID, in: entries.map(\.exerciseID), basedOn: sessions) else {
            return next
        }
        return min(max(usual, next), entries.count)
    }

    // MARK: - Exercise Picker

    /// Muscle groups ordered by how many exercises in the workout use them (most first).
    /// Groups not in the workout follow alphabetically.
    static func muscleGroupOrder(
        for entries: [WorkoutExerciseEntry],
        allGroups: [String],
        exercises: [Exercise]
    ) -> [String] {
        let library = Dictionary(exercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var counts: [String: Int] = [:]
        for entry in entries {
            if let group = library[entry.exerciseID]?.muscleGroup {
                counts[group, default: 0] += 1
            }
        }
        return allGroups.sorted { lhs, rhs in
            let (left, right) = (counts[lhs] ?? 0, counts[rhs] ?? 0)
            return left != right ? left > right : lhs < rhs
        }
    }

    /// Exercises to show at the top of the picker: the routine's suggestions first,
    /// then the exercises you do most often in this workout's muscle groups.
    static func pickerSuggestions(
        for entries: [WorkoutExerciseEntry],
        routine: WorkoutRoutine?,
        exercises: [Exercise],
        workouts: [WorkoutEntry],
        now: Date = Date()
    ) -> [Exercise] {
        let library = activeLibrary(exercises)
        let inWorkout = Set(entries.map(\.exerciseID))
        var result: [Exercise] = []

        func append(_ exerciseID: UUID) {
            guard result.count < maximumPickerSuggestions,
                  !inWorkout.contains(exerciseID),
                  !result.contains(where: { $0.id == exerciseID }),
                  let exercise = library[exerciseID] else { return }
            result.append(exercise)
        }

        // 1. Routine suggestions
        if let routine {
            let sessions = recentSessions(of: routine, now: now)
            addedExercises(for: routine, sessions: sessions, exercises: exercises).forEach { append($0.exerciseID) }
        }

        // 2. Most frequent recent exercises in this workout's muscle groups
        let groups = Set(entries.compactMap { library[$0.exerciseID]?.muscleGroup })
        guard !groups.isEmpty else { return result }

        let cutoff = Calendar.current.date(byAdding: .day, value: -pickerHistoryDays, to: now) ?? .distantPast
        var frequency: [UUID: Int] = [:]
        for workout in workouts where workout.workoutDate >= cutoff {
            for exerciseID in loggedExerciseIDs(in: workout) {
                if let group = library[exerciseID]?.muscleGroup, groups.contains(group) {
                    frequency[exerciseID, default: 0] += 1
                }
            }
        }
        frequency
            .sorted { $0.value != $1.value ? $0.value > $1.value : (library[$0.key]?.name ?? "") < (library[$1.key]?.name ?? "") }
            .forEach { append($0.key) }

        return result
    }

    // MARK: - Routine Changes

    /// Compares the exercises actually logged (weight or reps entered) with the routine.
    /// Returns nil if they match, or if nothing was logged.
    static func routineChanges(
        for routine: WorkoutRoutine,
        entries: [WorkoutExerciseEntry]
    ) -> RoutineChanges? {
        var seen = Set<UUID>()
        let logged = entries.filter { $0.hasLoggedData && seen.insert($0.exerciseID).inserted }
        guard !logged.isEmpty else { return nil }

        let loggedIDs = logged.map(\.exerciseID)
        let routineExercises = routine.orderedExercises
        let routineIDs = routineExercises.map(\.id)

        let added = logged.filter { !routineIDs.contains($0.exerciseID) }.map(\.exerciseName)
        let removed = routineExercises.filter { !loggedIDs.contains($0.id) }.map(\.name)

        // Order changed if exercises in both lists appear in a different relative order
        let commonInLoggedOrder = loggedIDs.filter { routineIDs.contains($0) }
        let commonInRoutineOrder = routineIDs.filter { loggedIDs.contains($0) }
        let isReordered = commonInLoggedOrder != commonInRoutineOrder

        guard !added.isEmpty || !removed.isEmpty || isReordered else { return nil }
        return RoutineChanges(loggedOrder: loggedIDs, addedNames: added, removedNames: removed, isReordered: isReordered)
    }

    // MARK: - Helpers

    /// Exercises in a workout that actually had weight or reps logged.
    /// Routine exercises are saved even if left empty, so presence alone doesn't mean "done".
    static func loggedExerciseIDs(in workout: WorkoutEntry) -> Set<UUID> {
        Set(workout.exercisesData
            .filter { $0.allWeightReps.contains { $0.weight > 0 || $0.reps > 0 } }
            .map(\.exerciseID))
    }

    private static func activeLibrary(_ exercises: [Exercise]) -> [UUID: Exercise] {
        Dictionary(
            exercises.filter { !$0.isArchived }.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
    }
}

extension WorkoutExerciseEntry {
    /// True once any weight or reps have been entered for this exercise
    var hasLoggedData: Bool {
        sets.contains { set in
            set.weightsAndReps.contains { $0.weight > 0 || $0.reps > 0 }
        }
    }
}
