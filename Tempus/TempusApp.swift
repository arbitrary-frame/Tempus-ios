//
//  TempusApp.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI
import SwiftData

enum PostOnboardingAction {
    case none
    case browsePresets
    case createWorkout
}

@main
struct TempusApp: App {
    @State private var themeManager = ThemeManager()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @State private var selectedTab: AppTab = .workouts
    @State private var postOnboardingAction: PostOnboardingAction = .none

    /// Shared container, or the error that prevented it from opening
    private let containerResult: Result<ModelContainer, Error> = TempusApp.makeModelContainer()

    var body: some Scene {
        WindowGroup {
            switch containerResult {
            case .success(let container):
                Group {
                    if hasCompletedOnboarding {
                        ContentView(selectedTab: $selectedTab, postOnboardingAction: $postOnboardingAction)
                            .onOpenURL { url in
                                handleDeepLink(url)
                            }
                    } else {
                        OnboardingView(postOnboardingAction: $postOnboardingAction)
                    }
                }
                .environment(themeManager)
                .preferredColorScheme(themeManager.colorScheme)
                .modelContainer(container)

            case .failure(let error):
                DatabaseErrorView(error: error)
            }
        }
    }

    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "tempus" else { return }

        switch url.host {
        case "workouts":
            // Home screen widgets open the Workouts tab
            selectedTab = .workouts
        case "workout":
            // The Live Activity reopens the workout in progress (if it isn't already on screen)
            selectedTab = .workouts
            ActiveWorkoutStore.shared.resume()
        default:
            break
        }
    }

    /// Opens the shared App Group database. Never crashes: failures are surfaced to the user
    /// so the existing store file is left untouched.
    private static func makeModelContainer() -> Result<ModelContainer, Error> {
        DatabaseMigration.migrateToAppGroupIfNeeded()

        guard let databaseURL = AppGroup.databaseURL else {
            return .failure(DatabaseError.appGroupUnavailable(AppGroup.identifier))
        }

        let schema = Schema([Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])

        do {
            let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(url: databaseURL)])
            migrateRoutineExerciseOrder(container: container)
            return .success(container)
        } catch {
            return .failure(error)
        }
    }

    /// Populates `exerciseIDs` for routines created before order was stored explicitly
    private static func migrateRoutineExerciseOrder(container: ModelContainer) {
        let context = ModelContext(container)
        guard let routines = try? context.fetch(FetchDescriptor<WorkoutRoutine>()) else { return }

        var changed = false
        for routine in routines where routine.exerciseIDs.isEmpty && !routine.exercises.isEmpty {
            routine.exerciseIDs = routine.exercises.map(\.id)
            changed = true
        }

        if changed {
            try? context.save()
        }
    }
}

enum DatabaseError: LocalizedError {
    case appGroupUnavailable(String)

    var errorDescription: String? {
        switch self {
        case .appGroupUnavailable(let identifier):
            "The shared App Group container '\(identifier)' could not be found. Check the app's entitlements."
        }
    }
}

/// Shown instead of crashing if the database cannot be opened
struct DatabaseErrorView: View {
    let error: Error

    var body: some View {
        ContentUnavailableView {
            Label("Unable to Open Your Data", systemImage: "externaldrive.badge.exclamationmark")
        } description: {
            Text("Tempus couldn't open its database. Your data has not been changed. Please try restarting the app.\n\n\(error.localizedDescription)")
        }
    }
}
