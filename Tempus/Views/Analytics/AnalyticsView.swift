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



    var body: some View {
        NavigationStack {
            Group {
                if workouts.isEmpty {
                    ContentUnavailableView {
                        Label("No Progress Yet", systemImage: "chart.line.uptrend.xyaxis")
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
            .navigationTitle("Progress")
        }
    }
}

// MARK: - Streak Badge Component
/// Consecutive weeks meeting the weekly goal. Shown on the Workouts tab only.
/// At 0 it shows a quiet outline flame instead of a "0".
struct StreakBadge: View {
    let currentStreak: Int
    let weeklyGoal: Int
    @State private var showingInfo = false

    private var isActive: Bool { currentStreak > 0 }

    var body: some View {
        Button {
            HapticManager.shared.trigger(.light)
            showingInfo = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: isActive ? "flame.fill" : "flame")
                    .symbolRenderingMode(isActive ? .multicolor : .monochrome)
                    .foregroundStyle(isActive ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                if isActive {
                    Text("\(currentStreak)")
                        .font(.metric(.headline))
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText(value: Double(currentStreak)))
                }
            }
        }
        .accessibilityLabel(isActive ? "Week streak: \(currentStreak)" : "No week streak yet")
        .popover(isPresented: $showingInfo, arrowEdge: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text(isActive ? "\(currentStreak)-Week Streak" : "Week Streak")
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

#Preview {
    AnalyticsView()
        .modelContainer(for: [Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])
}
