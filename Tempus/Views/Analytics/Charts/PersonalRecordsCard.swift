//
//  PersonalRecordsCard.swift
//  Tempus
//
//  Created by Ronak Pattani on 02/10/2025.
//

import SwiftUI

struct PersonalRecordsCard: View {
    let workouts: [WorkoutEntry]
    let exercises: [Exercise]
    /// Opens that exercise's history
    var onSelect: ((ExercisePRGroup) -> Void)? = nil
    /// Source for the zoom transition into an exercise
    var transition: Namespace.ID? = nil
    @State private var showingAllPRs = false

    private var allPRs: [ExercisePRGroup] {
        AnalyticsService.personalRecordGroups(workouts: workouts, exercises: exercises)
    }

    private var recentPRs: [ExercisePRGroup] {
        Array(allPRs.prefix(3))
    }

    var body: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 16) {
                // Header (tappable)
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Personal Records")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text(allPRs.isEmpty ? "No PRs yet" : "3 most recent PRs")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "trophy.fill")
                        .font(.title2)
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    HapticManager.shared.trigger(.light)
                    showingAllPRs = true
                }

                if recentPRs.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "trophy.fill")
                            .font(.title)
                            .foregroundStyle(.secondary)
                        Text("No personal records yet")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Keep lifting to set your first PR!")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                } else {
                    // Recent PRs: tap for that lift's history
                    VStack(spacing: 12) {
                        ForEach(recentPRs) { prGroup in
                            Button {
                                HapticManager.shared.trigger(.light)
                                onSelect?(prGroup)
                            } label: {
                                PRRow(prGroup: prGroup)
                            }
                            .buttonStyle(PressableCardStyle())
                            .modifier(OptionalZoomSource(id: prGroup.exerciseID, namespace: transition))
                        }
                    }

                    // View all button
                    Button {
                        HapticManager.shared.trigger(.light)
                        showingAllPRs = true
                    } label: {
                        HStack {
                            Text("View All \(allPRs.count) PRs")
                                .font(.subheadline.bold())
                            Image(systemName: "chevron.right")
                                .font(.caption)
                        }
                        .foregroundStyle(.accent)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .tempusCard(padding: 20)
        }
        .sheet(isPresented: $showingAllPRs) {
            PersonalRecordsListView(workouts: workouts, exercises: exercises)
        }
    }
}

/// `matchedTransitionSource` only when a namespace is provided
struct OptionalZoomSource: ViewModifier {
    let id: UUID
    let namespace: Namespace.ID?

    func body(content: Content) -> some View {
        if let namespace {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}

struct PRRow: View {
    let prGroup: ExercisePRGroup

    private var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: prGroup.latestPR.date, relativeTo: Date())
    }

    var body: some View {
        HStack(spacing: 12) {
            // Exercise info
            VStack(alignment: .leading, spacing: 4) {
                Text(prGroup.exerciseName)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(prGroup.muscleGroup)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // PR details
            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 4) {
                    Text("\(TempusFormat.weight(prGroup.latestPR.weight))kg")
                        .font(.subheadline.bold())
                        .foregroundStyle(.accent)
                    Text("×")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(prGroup.latestPR.reps)")
                        .font(.subheadline.bold())
                        .foregroundStyle(.accent)
                }

                Text(formattedDate)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(Color.insetBackground, in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
    }
}

#Preview {
    PersonalRecordsCard(workouts: [], exercises: [])
        .padding()
}
