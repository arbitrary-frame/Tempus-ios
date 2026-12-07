//
//  ContentView.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI
import SwiftData

/// Top-level sections. Settings lives behind the gear on the Workouts tab.
enum AppTab: Hashable {
    case workouts, routines, exercises, progress
}

struct ContentView: View {
    @Binding var selectedTab: AppTab
    @Binding var postOnboardingAction: PostOnboardingAction
    @State private var showPresetBrowser = false
    @State private var showWorkoutLogger = false
    @State private var activeWorkout = ActiveWorkoutStore.shared
    @State private var showingDiscardActiveWorkout = false
    @Query(sort: \WorkoutRoutine.name) private var routines: [WorkoutRoutine]

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Workouts", systemImage: "figure.strengthtraining.traditional", value: AppTab.workouts) {
                WorkoutsListView(showWorkoutLoggerFromOnboarding: $showWorkoutLogger)
            }

            Tab("Routines", systemImage: "arrow.triangle.2.circlepath", value: AppTab.routines) {
                WorkoutRoutinesListView()
            }

            Tab("Exercises", systemImage: "list.bullet.clipboard", value: AppTab.exercises) {
                ExercisesListView(showPresetBrowserFromOnboarding: $showPresetBrowser)
            }

            Tab("Progress", systemImage: "chart.line.uptrend.xyaxis", value: AppTab.progress) {
                AnalyticsView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        // Workout in progress: mini bar above the tab bar, tap to return to it
        .activeWorkoutAccessory(isEnabled: activeWorkout.draft != nil) {
            if let draft = activeWorkout.draft {
                ActiveWorkoutAccessory(
                    draft: draft,
                    onOpen: {
                        HapticManager.shared.trigger(.light)
                        activeWorkout.resume()
                    },
                    onDiscard: { showingDiscardActiveWorkout = true }
                )
            }
        }
        .fullScreenCover(isPresented: $activeWorkout.isShowingLogger) {
            if let draft = activeWorkout.draft {
                WorkoutLoggingView(
                    date: draft.date,
                    routine: routines.first { $0.id == draft.routineID },
                    draft: draft
                )
            }
        }
        .confirmationDialog(
            "Discard \(activeWorkout.draft?.name ?? "this workout")?",
            isPresented: $showingDiscardActiveWorkout,
            titleVisibility: .visible
        ) {
            Button("Discard Workout", role: .destructive) {
                HapticManager.shared.trigger(.warning)
                withAnimation(.snappy) {
                    activeWorkout.clear()
                }
            }
            Button("Keep", role: .cancel) {}
        } message: {
            Text("The sets you've entered will be lost.")
        }
        .onAppear {
            handlePostOnboardingAction()
        }
    }

    private func handlePostOnboardingAction() {
        switch postOnboardingAction {
        case .browsePresets:
            // The Exercises tab presents the browser when it appears
            selectedTab = .exercises
            showPresetBrowser = true
            postOnboardingAction = .none
        case .createWorkout:
            // The Workouts tab presents the logger when it appears
            selectedTab = .workouts
            showWorkoutLogger = true
            postOnboardingAction = .none
        case .none:
            break
        }
    }
}

#Preview {
    ContentView(selectedTab: .constant(.workouts), postOnboardingAction: .constant(.none))
        .modelContainer(for: [Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])
}