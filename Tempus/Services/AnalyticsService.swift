//
//  AnalyticsService.swift
//  Tempus
//
//  Created by Ronak Pattani on 02/10/2025.
//

import Foundation

/// Centralised analytics calculations.
///
/// Exercises are always matched by `exerciseID` (never by name) so that renaming
/// an exercise keeps its full history together.
enum AnalyticsService {

    // MARK: - Lookups

    /// The logged data for a given exercise within a workout, if present
    static func exerciseData(for exerciseID: UUID, in workout: WorkoutEntry) -> WorkoutExerciseData? {
        workout.exercisesData.first { $0.exerciseID == exerciseID }
    }

    /// Current display name for an exercise: library name if it still exists,
    /// otherwise the most recent name recorded in a workout.
    static func displayName(for exerciseID: UUID, exercises: [Exercise], workouts: [WorkoutEntry]) -> String {
        if let exercise = exercises.first(where: { $0.id == exerciseID }) {
            return exercise.name
        }
        let latest = workouts
            .sorted { $0.workoutDate > $1.workoutDate }
            .lazy
            .compactMap { exerciseData(for: exerciseID, in: $0) }
            .first
        return latest?.exerciseName ?? "Unknown Exercise"
    }

    // MARK: - Personal Records

    /// Detect personal records (new best estimated 1RM) for an exercise, oldest first
    static func detectPersonalRecords(for exerciseID: UUID, in workouts: [WorkoutEntry]) -> [PersonalRecord] {
        var records: [PersonalRecord] = []
        var currentBest1RM: Double = 0

        for workout in workouts.sorted(by: { $0.workoutDate < $1.workoutDate }) {
            guard let exercise = exerciseData(for: exerciseID, in: workout) else { continue }

            for weightRep in exercise.allWeightReps where weightRep.reps > 0 && weightRep.weight > 0 {
                let estimated1RM = estimate1RM(weight: weightRep.weight, reps: weightRep.reps)
                if estimated1RM > currentBest1RM {
                    currentBest1RM = estimated1RM
                    records.append(PersonalRecord(
                        date: workout.workoutDate,
                        weight: weightRep.weight,
                        reps: weightRep.reps,
                        estimatedOneRM: estimated1RM
                    ))
                }
            }
        }

        return records
    }

    /// Exercises in a just-logged workout that beat the best estimated 1RM from earlier
    /// workouts (on or before `date`). First-ever sessions aren't counted as PRs.
    static func newPersonalRecords(
        in exercises: [WorkoutExerciseData],
        on date: Date,
        comparedTo workouts: [WorkoutEntry]
    ) -> [NewPersonalRecord] {
        let earlier = workouts.filter { $0.workoutDate <= date }

        return exercises.compactMap { exercise in
            let best = exercise.allWeightReps
                .filter { $0.weight > 0 && $0.reps > 0 }
                .max { estimate1RM(weight: $0.weight, reps: $0.reps) < estimate1RM(weight: $1.weight, reps: $1.reps) }
            guard let best else { return nil }

            let previousBest = earlier
                .compactMap { exerciseData(for: exercise.exerciseID, in: $0) }
                .flatMap(\.allWeightReps)
                .filter { $0.weight > 0 && $0.reps > 0 }
                .map { estimate1RM(weight: $0.weight, reps: $0.reps) }
                .max()
            guard let previousBest, estimate1RM(weight: best.weight, reps: best.reps) > previousBest else { return nil }

            return NewPersonalRecord(exerciseName: exercise.exerciseName, weight: best.weight, reps: best.reps)
        }
    }

    /// PR summary for every exercise that has at least one PR, newest PR first
    static func personalRecordGroups(workouts: [WorkoutEntry], exercises: [Exercise]) -> [ExercisePRGroup] {
        let exerciseIDs = Set(workouts.flatMap { $0.exercisesData.map(\.exerciseID) })

        return exerciseIDs.compactMap { exerciseID -> ExercisePRGroup? in
            let prs = detectPersonalRecords(for: exerciseID, in: workouts)
            guard let latestPR = prs.max(by: { $0.date < $1.date }) else { return nil }

            return ExercisePRGroup(
                exerciseID: exerciseID,
                exerciseName: displayName(for: exerciseID, exercises: exercises, workouts: workouts),
                muscleGroup: exercises.first { $0.id == exerciseID }?.muscleGroup ?? MuscleGroup.other.rawValue,
                latestPR: latestPR,
                totalPRs: prs.count
            )
        }
        .sorted { $0.latestPR.date > $1.latestPR.date }
    }

    // MARK: - 1RM Estimation

    /// Estimate 1 rep max using the Brzycki formula: weight × (36 / (37 − reps))
    static func estimate1RM(weight: Double, reps: Int) -> Double {
        // 1 rep is already the 1RM; formula is only valid below 37 reps
        guard reps > 1, reps < 37 else { return weight }
        return weight * (36.0 / (37.0 - Double(reps)))
    }

    // MARK: - Averages

    /// Average weight per logged entry for an exercise
    static func averageWeight(for exerciseID: UUID, in workouts: [WorkoutEntry]) -> Double? {
        let entries = workouts.compactMap { exerciseData(for: exerciseID, in: $0) }.flatMap(\.allWeightReps)
        guard !entries.isEmpty else { return nil }
        return entries.reduce(0) { $0 + $1.weight } / Double(entries.count)
    }

    /// Average reps per logged entry for an exercise
    static func averageReps(for exerciseID: UUID, in workouts: [WorkoutEntry]) -> Double? {
        let entries = workouts.compactMap { exerciseData(for: exerciseID, in: $0) }.flatMap(\.allWeightReps)
        guard !entries.isEmpty else { return nil }
        return Double(entries.reduce(0) { $0 + $1.reps }) / Double(entries.count)
    }

    // MARK: - Weekly Goals & Streaks

    /// Start of the week containing `date`
    static func weekStart(for date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfWeek(for: date)
    }

    /// Number of workouts per week, keyed by week start date
    static func workoutsByWeek(_ workouts: [WorkoutEntry], calendar: Calendar = .current) -> [Date: Int] {
        var result: [Date: Int] = [:]
        for workout in workouts {
            result[calendar.startOfWeek(for: workout.workoutDate), default: 0] += 1
        }
        return result
    }

    /// Consecutive weeks meeting the weekly goal, counting back from now.
    /// The current week only counts once its goal is met (an in-progress week doesn't break the streak).
    static func currentStreak(workouts: [WorkoutEntry], weeklyGoal: Int, now: Date = Date(), calendar: Calendar = .current) -> Int {
        guard weeklyGoal > 0 else { return 0 }

        let counts = workoutsByWeek(workouts, calendar: calendar)
        var week = calendar.startOfWeek(for: now)
        var streak = 0

        // Current week in progress: don't count it yet, but don't break the streak either
        if (counts[week] ?? 0) < weeklyGoal {
            guard let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: week) else { return 0 }
            week = previous
        }

        while (counts[week] ?? 0) >= weeklyGoal {
            streak += 1
            guard let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: week) else { break }
            week = previous
        }

        return streak
    }

    /// Total number of weeks in which the weekly goal was met
    static func totalGoalsMet(workouts: [WorkoutEntry], weeklyGoal: Int) -> Int {
        guard weeklyGoal > 0 else { return 0 }
        return workoutsByWeek(workouts).values.filter { $0 >= weeklyGoal }.count
    }
}

// MARK: - Supporting Models

/// Represents a personal record achievement
struct PersonalRecord: Identifiable, Codable, Sendable {
    let id: UUID
    let date: Date
    let weight: Double
    let reps: Int
    let estimatedOneRM: Double

    init(date: Date, weight: Double, reps: Int, estimatedOneRM: Double) {
        self.id = UUID()
        self.date = date
        self.weight = weight
        self.reps = reps
        self.estimatedOneRM = estimatedOneRM
    }
}

/// A PR set in the workout just logged
struct NewPersonalRecord: Identifiable, Hashable {
    let id = UUID()
    let exerciseName: String
    let weight: Double
    let reps: Int
}

/// PR summary for a single exercise
struct ExercisePRGroup: Identifiable {
    let exerciseID: UUID
    let exerciseName: String
    let muscleGroup: String
    let latestPR: PersonalRecord
    let totalPRs: Int

    var id: UUID { exerciseID }
}
