//
//  WorkoutStatsProvider.swift
//  TempusWidget
//
//  Created by Ronak Pattani on 01/10/2025.
//

import WidgetKit
import SwiftUI
import SwiftData

struct WorkoutStatsProvider: TimelineProvider {
    typealias Entry = WorkoutStatsEntry

    /// Shared read-only container pointing at the app's App Group database
    private static let modelContainer: ModelContainer? = {
        guard let databaseURL = AppGroup.databaseURL else { return nil }
        let schema = Schema([Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])
        return try? ModelContainer(for: schema, configurations: [ModelConfiguration(url: databaseURL)])
    }()

    func placeholder(in context: Context) -> WorkoutStatsEntry {
        WorkoutStatsEntry(
            date: Date(),
            workoutsCompleted: 2,
            weeklyGoal: 3,
            exercisesThisWeek: 8,
            setsThisWeek: 24,
            totalWeightThisWeek: 1250.0,
            totalWeightLastWeek: 1000.0
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (WorkoutStatsEntry) -> Void) {
        Task { @MainActor in
            completion(generateEntry())
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WorkoutStatsEntry>) -> Void) {
        Task { @MainActor in
            let entry = generateEntry()

            // Refresh just after midnight so a new week (and day) is picked up promptly.
            // The app also reloads timelines whenever workouts change.
            let calendar = Calendar.current
            let nextMidnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date()))
                ?? Date().addingTimeInterval(3600)

            completion(Timeline(entries: [entry], policy: .after(nextMidnight)))
        }
    }

    @MainActor
    private func generateEntry() -> WorkoutStatsEntry {
        let weeklyGoal = UserDefaults.shared.weeklyWorkoutGoal
        let emptyEntry = WorkoutStatsEntry(
            date: Date(),
            workoutsCompleted: 0,
            weeklyGoal: weeklyGoal,
            exercisesThisWeek: 0,
            totalWeightThisWeek: 0,
            totalWeightLastWeek: nil
        )

        guard let context = Self.modelContainer?.mainContext else { return emptyEntry }

        let calendar = Calendar.current
        let startOfWeek = calendar.startOfWeek(for: Date())
        guard let startOfLastWeek = calendar.date(byAdding: .weekOfYear, value: -1, to: startOfWeek) else {
            return emptyEntry
        }

        let thisWeekDescriptor = FetchDescriptor<WorkoutEntry>(
            predicate: #Predicate { $0.workoutDate >= startOfWeek }
        )
        let lastWeekDescriptor = FetchDescriptor<WorkoutEntry>(
            predicate: #Predicate { $0.workoutDate >= startOfLastWeek && $0.workoutDate < startOfWeek }
        )

        do {
            let workouts = try context.fetch(thisWeekDescriptor)
            let lastWeekWorkouts = try context.fetch(lastWeekDescriptor)

            let logged = workouts.flatMap(\.exercisesData).map { $0.sets.filter(\.hasData) }

            return WorkoutStatsEntry(
                date: Date(),
                workoutsCompleted: workouts.count,
                weeklyGoal: weeklyGoal,
                // Only exercises with logged sets count, as in the app
                exercisesThisWeek: logged.filter { !$0.isEmpty }.count,
                setsThisWeek: logged.reduce(0) { $0 + $1.count },
                totalWeightThisWeek: workouts.reduce(0) { $0 + $1.totalVolume },
                totalWeightLastWeek: lastWeekWorkouts.isEmpty ? nil : lastWeekWorkouts.reduce(0) { $0 + $1.totalVolume }
            )
        } catch {
            return emptyEntry
        }
    }
}
