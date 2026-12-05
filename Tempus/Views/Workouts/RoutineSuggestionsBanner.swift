//
//  RoutineSuggestionsBanner.swift
//  Tempus
//
//  Shown at the top of a workout started from a routine. Suggests exercises
//  you've recently added to this routine, and flags routine exercises you
//  haven't done lately.
//

import SwiftUI

struct RoutineSuggestionsBanner: View {
    let routineName: String
    let added: [RoutineSuggestion]
    let skipped: [RoutineSuggestion]
    let onAdd: (RoutineSuggestion) -> Void
    let onAddToRoutine: (RoutineSuggestion) -> Void
    let onRemoveFromRoutine: (RoutineSuggestion) -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label("Recently in \(routineName)", systemImage: "sparkles")
                    .font(.subheadline.bold())
                    .foregroundStyle(.accent)
                    .symbolRenderingMode(.hierarchical)

                Spacer()

                Button {
                    HapticManager.shared.trigger(.light)
                    onDismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .symbolRenderingMode(.hierarchical)
                }
                .buttonStyle(.borderless)
            }

            if !added.isEmpty {
                FlowLayout(spacing: 8) {
                    ForEach(added) { suggestion in
                        addedChip(suggestion)
                    }
                }
            }

            if !skipped.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Not done lately")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)

                    FlowLayout(spacing: 8) {
                        ForEach(skipped) { suggestion in
                            skippedChip(suggestion)
                        }
                    }
                }
            }

            Text(added.isEmpty ? "Tap for options" : "Tap to add · Hold for more options")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }

    /// Tap adds to this workout; long press offers adding to the routine as well
    private func addedChip(_ suggestion: RoutineSuggestion) -> some View {
        Menu {
            Button("Add to Workout", systemImage: "plus") {
                onAdd(suggestion)
            }
            Button("Add to Workout & \(routineName)", systemImage: "plus.square.on.square") {
                onAddToRoutine(suggestion)
            }
        } label: {
            chipLabel(
                title: suggestion.exerciseName,
                subtitle: suggestion.frequencyText,
                systemImage: "plus",
                tint: .accentColor
            )
        } primaryAction: {
            onAdd(suggestion)
        }
        .buttonStyle(.borderless)
    }

    /// Tap offers removing the exercise from the routine
    private func skippedChip(_ suggestion: RoutineSuggestion) -> some View {
        Menu {
            Button("Remove from \(routineName)", systemImage: "minus.circle", role: .destructive) {
                onRemoveFromRoutine(suggestion)
            }
        } label: {
            chipLabel(
                title: suggestion.exerciseName,
                subtitle: suggestion.frequencyText,
                systemImage: "minus",
                tint: .secondary
            )
        }
        .buttonStyle(.borderless)
    }

    private func chipLabel(title: String, subtitle: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.caption.bold())
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    List {
        RoutineSuggestionsBanner(
            routineName: "Leg Day",
            added: [
                RoutineSuggestion(exerciseID: UUID(), exerciseName: "Calf Raise", sessionsDone: 4, sessionsConsidered: 5),
                RoutineSuggestion(exerciseID: UUID(), exerciseName: "Hip Thrust", sessionsDone: 2, sessionsConsidered: 5)
            ],
            skipped: [
                RoutineSuggestion(exerciseID: UUID(), exerciseName: "Leg Extension", sessionsDone: 0, sessionsConsidered: 5)
            ],
            onAdd: { _ in },
            onAddToRoutine: { _ in },
            onRemoveFromRoutine: { _ in },
            onDismiss: {}
        )
    }
}
