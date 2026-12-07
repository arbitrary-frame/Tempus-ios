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

    /// Starts collapsed to a single row so it doesn't dominate the start of a workout
    @State private var isExpanded = false

    /// e.g. "Calf Raise, Hip Thrust · 1 not done lately"
    private var summary: String {
        var parts: [String] = []
        if !added.isEmpty {
            parts.append(added.map(\.exerciseName).joined(separator: ", "))
        }
        if !skipped.isEmpty {
            parts.append("\(skipped.count) not done lately")
        }
        return parts.joined(separator: " · ")
    }

    private var title: String {
        let count = added.count
        return count == 0
            ? "\(routineName) suggestions"
            : "\(count) suggestion\(count == 1 ? "" : "s") from recent \(routineName) sessions"
    }

    /// Subtitle under the title. Always one line so the header never changes height
    /// (a changing header height mid-animation was a source of jitter).
    private var subtitle: String {
        if !isExpanded { return summary }
        return added.isEmpty ? "Tap an exercise for options" : "Tap to add · Hold for more options"
    }

    /// Returned as separate List rows so expanding/collapsing uses the List's own
    /// row insertion animation, rather than resizing a single row.
    var body: some View {
        Group {
            header

            if isExpanded {
                if !added.isEmpty {
                    FlowLayout(spacing: 8) {
                        ForEach(added) { suggestion in
                            addedChip(suggestion)
                        }
                    }
                    .padding(.vertical, 4)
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
                    .padding(.vertical, 4)
                }
            }
        }
    }

    /// Compact summary row. Tap to expand or collapse.
    private var header: some View {
        HStack(spacing: 10) {
            Button {
                HapticManager.shared.trigger(.light)
                withAnimation(.snappy) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(.accent)
                        .symbolRenderingMode(.hierarchical)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .contentTransition(.opacity)
                    }

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)

            Button {
                HapticManager.shared.trigger(.light)
                onDismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .accessibilityLabel("Dismiss suggestions")
                    .foregroundStyle(.secondary)
                    .symbolRenderingMode(.hierarchical)
            }
            .buttonStyle(.borderless)
        }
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
