//
//  AnalyticsView.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI
import SwiftData

struct AnalyticsView: View {
    @Query(sort: \WorkoutEntry.workoutDate, order: .reverse) private var workouts: [WorkoutEntry]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @AppStorage(SharedDefaultsKey.weeklyWorkoutGoal, store: .shared) private var weeklyWorkoutGoal: Int = 3
    @AppStorage(DeloadKey.weeks) private var deloadWeeksRaw: String = ""
    @State private var searchText = ""
    @State private var selectedLift: Exercise?
    @Namespace private var liftTransition

    private var weeks: [WeekPoint] { ProgressData.weeks(from: workouts, deloadWeeksRaw: deloadWeeksRaw) }

    private var lifts: [LiftSummary] { LiftSummary.all(workouts: workouts, exercises: exercises) }

    private var filteredLifts: [LiftSummary] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return lifts }
        return lifts.filter {
            $0.exercise.name.localizedCaseInsensitiveContains(query)
                || $0.exercise.muscleGroup.localizedCaseInsensitiveContains(query)
        }
    }

    private var isSearching: Bool { !searchText.trimmingCharacters(in: .whitespaces).isEmpty }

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
                        LazyVStack(spacing: Spacing.md) {
                            if !isSearching {
                                ProgressSummaryGrid(
                                    streak: AnalyticsService.currentStreak(workouts: workouts, weeklyGoal: weeklyWorkoutGoal),
                                    goalsMet: AnalyticsService.totalGoalsMet(workouts: workouts, weeklyGoal: weeklyWorkoutGoal),
                                    monthVolume: ProgressData.volumeThisMonth(workouts: workouts),
                                    monthPRs: ProgressData.personalRecordsThisMonth(workouts: workouts)
                                )

                                WeeklyWorkoutsChartCard(weeks: weeks, weeklyGoal: weeklyWorkoutGoal)

                                WeeklyVolumeChartCard(weeks: weeks)

                                PersonalRecordsCard(
                                    workouts: workouts,
                                    exercises: exercises,
                                    onSelect: { group in
                                        selectedLift = exercises.first { $0.id == group.exerciseID }
                                    },
                                    transition: liftTransition
                                )
                            }

                            liftsCard
                        }
                        .padding(.horizontal, Spacing.md)
                        .padding(.vertical, Spacing.sm)
                    }
                    .background(Color.appBackground)
                    .searchable(text: $searchText, prompt: "Search lifts")
                }
            }
            .navigationTitle("Progress")
            .sheet(item: $selectedLift) { exercise in
                ExerciseHistoryView(exercise: exercise)
                    .navigationTransition(.zoom(sourceID: exercise.id, in: liftTransition))
            }
        }
    }

    /// Every lift you've logged; tap for its volume and progress
    private var liftsCard: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text("Lifts")
                    .font(.headline)
                Spacer()
                Text("\(filteredLifts.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if filteredLifts.isEmpty {
                Text(isSearching ? "No lifts match “\(searchText)”" : "Lifts appear here once you log sets")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, Spacing.xs)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(filteredLifts.enumerated()), id: \.element.id) { index, lift in
                        Button {
                            HapticManager.shared.trigger(.light)
                            selectedLift = lift.exercise
                        } label: {
                            LiftRow(lift: lift)
                        }
                        .buttonStyle(.plain)
                        .matchedTransitionSource(id: lift.exercise.id, in: liftTransition)

                        if index < filteredLifts.count - 1 {
                            Divider()
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tempusCard()
    }
}

// MARK: - Streak Badge Component
/// Consecutive weeks meeting the weekly goal. Shown on the Workouts tab only.
/// The flame is grey until this week's goal is met, then orange until the week ends.
/// At 0 it shows a quiet outline flame instead of a "0".
struct StreakBadge: View {
    let currentStreak: Int
    let weeklyGoal: Int
    /// This week's goal is already met: the flame is lit (orange) rather than grey
    var goalMetThisWeek: Bool = false
    @State private var showingInfo = false

    private var isActive: Bool { currentStreak > 0 }

    var body: some View {
        Button {
            HapticManager.shared.trigger(.light)
            showingInfo = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: isActive ? "flame.fill" : "flame")
                    .foregroundStyle(goalMetThisWeek ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                    // Bounces when the streak changes (SF Symbol effects respect Reduce Motion)
                    .symbolEffect(.bounce, value: currentStreak)
                if isActive {
                    Text("\(currentStreak)")
                        .font(.metric(.headline))
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText(value: Double(currentStreak)))
                }
            }
        }
        .accessibilityLabel(isActive ? "Week streak: \(currentStreak)" : "No week streak yet")
        .accessibilityValue(goalMetThisWeek ? "This week's goal is met" : "This week's goal isn't met yet")
        .popover(isPresented: $showingInfo, arrowEdge: .top) {
            VStack(alignment: .leading, spacing: 8) {
                Text(isActive ? "\(currentStreak)-Week Streak" : "Week Streak")
                    .font(.headline)

                Text("Consecutive weeks meeting your goal of \(weeklyGoal) workout\(weeklyGoal == 1 ? "" : "s") per week.")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)

                if goalMetThisWeek {
                    Label("This week's goal is met", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.positive)
                } else {
                    Text("The flame lights up when you meet this week's goal.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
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
