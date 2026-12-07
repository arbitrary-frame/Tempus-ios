//
//  AnalyticsView.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI
import SwiftData

struct AnalyticsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var workouts: [WorkoutEntry]
    @Query private var exercises: [Exercise]
    @AppStorage(SharedDefaultsKey.weeklyWorkoutGoal, store: .shared) private var weeklyWorkoutGoal: Int = 3

    // Total weeks where the goal was met
    private var totalGoalsMet: Int {
        AnalyticsService.totalGoalsMet(workouts: workouts, weeklyGoal: weeklyWorkoutGoal)
    }

    // Consecutive weeks meeting the goal
    private var currentStreak: Int {
        AnalyticsService.currentStreak(workouts: workouts, weeklyGoal: weeklyWorkoutGoal)
    }

    var body: some View {
        NavigationStack {
            Group {
                if workouts.isEmpty {
                    ContentUnavailableView {
                        Label("No Analytics Yet", systemImage: "chart.line.uptrend.xyaxis")
                    } description: {
                        Text("Log your first workout to see progress")
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            // Personal Records Card
                            PersonalRecordsCard(workouts: workouts, exercises: exercises)
                                .padding(.horizontal)

                            // Weekly Consistency Graph
                            ConsistencyGraphCard(workouts: workouts, weeklyGoal: weeklyWorkoutGoal)
                                .padding(.horizontal)

                            // Volume Progression Graph
                            VolumeProgressionCard(workouts: workouts)
                                .padding(.horizontal)
                        }
                        .padding(.top)
                    }
                    .background(Color.appBackground)
                }
            }
            .navigationTitle("Analytics")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    StreakBadge(currentStreak: currentStreak, weeklyGoal: weeklyWorkoutGoal)
                }
            }
        }
    }
}

// MARK: - Streak Badge Component
struct StreakBadge: View {
    let currentStreak: Int
    let weeklyGoal: Int
    @State private var showingInfo = false

    var body: some View {
        Button {
            HapticManager.shared.trigger(.light)
            showingInfo = true
        } label: {
            HStack(spacing: 4) {
                Text("🔥")
                    .font(.headline)
                Text("\(currentStreak)")
                    .font(.metric(.headline))
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .buttonStyle(NoHighlightButtonStyle())
        .popover(isPresented: $showingInfo, arrowEdge: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Week Streak")
                    .font(.headline)

                Text("Consecutive weeks meeting your goal of \(weeklyGoal) workout\(weeklyGoal == 1 ? "" : "s") per week.")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding()
            .frame(width: 240)
            .presentationCompactAdaptation(.popover)
        }
    }
}

// MARK: - Custom Button Style
struct NoHighlightButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.9 : 1.0)
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(for: [Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])
}
