//
//  PersonalRecordsListView.swift
//  Tempus
//
//  Created by Ronak Pattani on 02/10/2025.
//

import SwiftUI

struct PersonalRecordsListView: View {
    @Environment(\.dismiss) private var dismiss
    let workouts: [WorkoutEntry]
    let exercises: [Exercise]

    @State private var groupedPRs: [String: [ExercisePRGroup]] = [:]
    @State private var selectedExercise: ExercisePRGroup?
    @State private var showingInfo = false

    private func loadPRs() {
        groupedPRs = Dictionary(
            grouping: AnalyticsService.personalRecordGroups(workouts: workouts, exercises: exercises),
            by: \.muscleGroup
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if groupedPRs.isEmpty {
                    ContentUnavailableView {
                        Label("No Personal Records", systemImage: "trophy.fill")
                    } description: {
                        Text("Set a new PR by lifting heavier weights!")
                    }
                    .padding(.top, 100)
                } else {
                    LazyVStack(spacing: 20, pinnedViews: [.sectionHeaders]) {
                        ForEach(groupedPRs.keys.sorted(), id: \.self) { muscleGroup in
                            Section {
                                VStack(spacing: 12) {
                                    ForEach(groupedPRs[muscleGroup] ?? []) { prGroup in
                                        PRDetailRow(prGroup: prGroup)
                                            .onTapGesture {
                                                HapticManager.shared.trigger(.light)
                                                selectedExercise = prGroup
                                            }
                                    }
                                }
                                .padding(.horizontal)
                            } header: {
                                HStack {
                                    Text(muscleGroup)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text("\(groupedPRs[muscleGroup]?.count ?? 0) exercises")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal)
                                .padding(.vertical, 8)
                                .background(Color.appBackground)
                            }
                        }
                    }
                    .padding(.top)
                }
            }
            .background(Color.appBackground)
            .navigationTitle("Personal Records")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .accessibilityLabel("Close")
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .onAppear {
                loadPRs()
            }
            .sheet(item: $selectedExercise) { selection in
                ExerciseDetailView(
                    exerciseID: selection.exerciseID,
                    workouts: workouts,
                    exercises: exercises
                )
            }
        }
    }
}

struct PRDetailRow: View {
    let prGroup: ExercisePRGroup
    @State private var showingInfo = false

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateStyle = .medium
        return formatter.string(from: prGroup.latestPR.date)
    }

    private var estimated1RM: String {
        String(format: "%.1f", prGroup.latestPR.estimatedOneRM)
    }

    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(prGroup.exerciseName)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text("Latest PR: \(formattedDate)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                Divider()

                HStack(spacing: 20) {
                    // Weight x Reps
                    VStack(spacing: 4) {
                        HStack(spacing: 4) {
                            Text("\(Int(prGroup.latestPR.weight))")
                                .font(.title3.bold())
                                .foregroundStyle(.accent)
                            Text("kg")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("×")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                            Text("\(prGroup.latestPR.reps)")
                                .font(.title3.bold())
                                .foregroundStyle(.accent)
                        }
                        Text("Best Set")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)

                    Divider()
                        .frame(height: 30)

                    // Estimated 1RM
                    VStack(spacing: 4) {
                        HStack(spacing: 4) {
                            Text(estimated1RM)
                                .font(.title3.bold())
                                .foregroundStyle(.secondary)
                            Text("kg")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        HStack(spacing: 4) {
                            Text("Est. 1RM")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Button {
                                HapticManager.shared.trigger(.light)
                                showingInfo = true
                            } label: {
                                Image(systemName: "info.circle")
                                    .accessibilityLabel("About estimated one-rep max")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .popover(isPresented: $showingInfo, arrowEdge: .top) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Estimated 1RM")
                                .font(.headline)

                            Text("Max weight you could lift for 1 rep, calculated using:")
                                .font(.subheadline)
                                .fixedSize(horizontal: false, vertical: true)

                            Text("Weight ÷ (1.0278 - 0.0278 × Reps)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospaced()
                                .fixedSize(horizontal: false, vertical: true)

                            Text("Brzycki formula")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding()
                        .frame(width: 280)
                        .presentationCompactAdaptation(.popover)
                    }

                    Divider()
                        .frame(height: 30)

                    // Total PRs
                    VStack(spacing: 4) {
                        Text("\(prGroup.totalPRs)")
                            .font(.title3.bold())
                            .foregroundStyle(.positive)
                        Text("Total PRs")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .tempusCard(padding: 16)
        }
    }
}

#Preview {
    PersonalRecordsListView(workouts: [], exercises: [])
}
