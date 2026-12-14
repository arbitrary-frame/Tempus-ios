//
//  ExerciseCardSection.swift
//  Tempus
//
//  One exercise in the logger or editor, drawn as an inset-grouped List section (a card):
//  header (name → history, trash, long-press for a note), last session, column headings,
//  one row per set and the set buttons. Each set is its own row: swipe left to delete,
//  swipe right to add a drop set (also in the long-press menu).
//

import SwiftUI

// MARK: - Layout

/// Column widths shared by the headings and set rows so they line up
private enum SetColumns {
    static let number: CGFloat = 30
    static let weight: CGFloat = 86
    static let reps: CGFloat = 64
    static let spacing: CGFloat = 10
}

// MARK: - Exercise card

struct ExerciseCardSection: View {
    @Binding var entry: WorkoutExerciseEntry
    /// Last session for this exercise, used for chips and ghost values
    let previousData: WorkoutExerciseData?
    /// Set during a deload week: suggestions are scaled to this percentage with about half the sets
    var deloadPercent: Int? = nil
    /// Opens the exercise's lift history (nil when the exercise is no longer in the library)
    var onShowHistory: (() -> Void)? = nil
    let onRemove: () -> Void
    @FocusState.Binding var focusedField: Bool

    var body: some View {
        Section {
            // Name and deload note share a row so they sit together, not a row-height apart
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                header
                deloadNote
            }
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: Spacing.sm, leading: 16, bottom: 0, trailing: 12))

            if let previous = previousData, !previous.sets.isEmpty {
                lastSession(previous)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
            }

            columnHeadings
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 0, trailing: 16))

            ForEach($entry.sets) { $set in
                SetRow(
                    set: $set,
                    previousSet: previousSet(for: set),
                    isDeloadSuggestion: deloadPercent != nil,
                    focusedField: $focusedField
                )
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 12))
                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                    Button {
                        addDropSet(to: $set)
                    } label: {
                        Label("Drop Set", systemImage: "arrow.turn.down.right")
                    }
                    .tint(.accentColor)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    if entry.sets.count > 1 {
                        Button(role: .destructive) {
                            deleteSet(set)
                        } label: {
                            Label("Delete Set", systemImage: "trash")
                        }
                    }
                }
                .contextMenu {
                    Button {
                        addDropSet(to: $set)
                    } label: {
                        Label("Add Drop Set", systemImage: "arrow.turn.down.right")
                    }

                    if set.weightsAndReps.count > 1 {
                        Button {
                            removeLastDrop(from: $set)
                        } label: {
                            Label("Remove Drop Set", systemImage: "minus.circle")
                        }
                    }

                    if entry.sets.count > 1 {
                        Divider()
                        Button(role: .destructive) {
                            deleteSet(set)
                        } label: {
                            Label("Delete Set", systemImage: "trash")
                        }
                    }
                }

                // Each drop set is its own row, so adding one is a plain row insert
                ForEach(set.weightsAndReps.dropFirst()) { drop in
                    if let dropIndex = set.weightsAndReps.firstIndex(where: { $0.id == drop.id }) {
                        SetRow(
                            set: $set,
                            previousSet: previousSet(for: set),
                            index: dropIndex,
                            isDeloadSuggestion: deloadPercent != nil,
                            focusedField: $focusedField
                        )
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 6, trailing: 12))
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                removeDrop(drop.id, from: $set)
                            } label: {
                                Label("Remove Drop", systemImage: "trash")
                            }
                        }
                    }
                }
            }

            setButtons
                .listRowSeparator(.hidden)

            if entry.notes != nil {
                TextField("Exercise notes", text: Binding(
                    get: { entry.notes ?? "" },
                    set: { entry.notes = $0 }
                ), axis: .vertical)
                .lineLimit(1...4)
                .font(.subheadline)
                .listRowSeparator(.hidden)
            }
        }
    }

    // MARK: Header

    /// Name opens lift history (one tap); trash removes the exercise (one tap).
    /// Long-press the header for Add Note.
    private var header: some View {
        HStack(spacing: Spacing.xs) {
            Button {
                HapticManager.shared.trigger(.light)
                onShowHistory?()
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(entry.exerciseName)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        if onShowHistory != nil {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    if entry.isUnilateral {
                        Text("Unilateral · weight per side")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .tint(.primary)
            .disabled(onShowHistory == nil)
            .accessibilityHint(onShowHistory != nil ? "Shows lift history" : "")

            Spacer(minLength: Spacing.xs)

            Button(role: .destructive) {
                withAnimation(.snappy) {
                    onRemove()
                }
            } label: {
                Image(systemName: "trash")
                    .font(.subheadline)
                    .foregroundStyle(.red)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
                    .accessibilityLabel("Remove \(entry.exerciseName)")
            }
            .buttonStyle(.borderless)
        }
        .contextMenu {
            if entry.notes == nil {
                Button {
                    entry.notes = ""
                } label: {
                    Label("Add Note", systemImage: "note.text")
                }
            }
        }
    }

    @ViewBuilder
    private var deloadNote: some View {
        if let deloadPercent, let previous = previousData, !previous.sets.isEmpty {
            let count = DeloadService.deloadSetCount(from: previous.sets.count)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "arrow.down.right")
                    .accessibilityHidden(true)
                Text("Deload: \(count) set\(count == 1 ? "" : "s") at ↓\(deloadPercent)% of your last normal session")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.recovery)
            .padding(.bottom, Spacing.xxs)
        }
    }

    // MARK: Last session

    private func lastSession(_ previous: WorkoutExerciseData) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Last session")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(previous.sets, id: \.id) { set in
                        Button {
                            addSetFromPrevious(set)
                        } label: {
                            Text(set.displayText)
                                .font(.caption.monospacedDigit())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.insetBackground, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Adds a set with these values")
                    }
                }
            }
            .scrollClipDisabled()
        }
    }

    private var columnHeadings: some View {
        HStack(spacing: SetColumns.spacing) {
            Text("SET")
                .frame(width: SetColumns.number)
            Text("KG")
                .frame(width: SetColumns.weight)
            Text("×")
                .hidden()
            Text("REPS")
                .frame(width: SetColumns.reps)
            Spacer()
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }

    // MARK: Set buttons

    private var setButtons: some View {
        HStack(spacing: Spacing.sm) {
            Button {
                repeatSet()
            } label: {
                Label("Repeat Set", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .tint(.accentColor)
            .disabled(entry.sets.isEmpty)

            Button {
                addSet()
            } label: {
                Label("Add Set", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .tint(.secondary)
        }
        .buttonStyle(.bordered)
        .font(.subheadline.weight(.semibold))
        .labelStyle(.titleOnly)
    }

    // MARK: Actions

    /// The matching set from last session (same position, or last session's final set
    /// if this session has more sets), used for ghost values and ✓ fill.
    /// During a deload, only the first ~half of sets get suggestions, scaled down.
    private func previousSet(for set: WorkoutSet) -> WorkoutSet? {
        guard let previousSets = previousData?.sets, !previousSets.isEmpty else { return nil }
        let index = entry.sets.firstIndex { $0.id == set.id } ?? 0

        if let deloadPercent {
            guard index < DeloadService.deloadSetCount(from: previousSets.count) else { return nil }
            return DeloadService.deloadSet(from: previousSets[min(index, previousSets.count - 1)], percent: deloadPercent)
        }

        return index < previousSets.count ? previousSets[index] : previousSets.last
    }

    private func addSet() {
        HapticManager.shared.trigger(.light)
        withAnimation(.snappy) {
            entry.sets.append(WorkoutSet(setNumber: entry.sets.count + 1, weightsAndReps: [WeightRep()]))
        }
    }

    /// Copies the last set's values (including drop sets) into a new, unticked set
    private func repeatSet() {
        guard let lastSet = entry.sets.last else { return }
        HapticManager.shared.trigger(.light)
        withAnimation(.snappy) {
            entry.sets.append(WorkoutSet(
                setNumber: entry.sets.count + 1,
                weightsAndReps: lastSet.weightsAndReps.map { WeightRep(weight: $0.weight, reps: $0.reps) }
            ))
        }
    }

    private func addSetFromPrevious(_ previousSet: WorkoutSet) {
        HapticManager.shared.trigger(.selection)
        withAnimation(.snappy) {
            entry.sets.append(WorkoutSet(
                setNumber: entry.sets.count + 1,
                weightsAndReps: previousSet.weightsAndReps.map { WeightRep(weight: $0.weight, reps: $0.reps) }
            ))
        }
    }

    private func deleteSet(_ set: WorkoutSet) {
        guard entry.sets.count > 1 else { return }
        HapticManager.shared.trigger(.light)
        withAnimation(.snappy) {
            entry.sets.removeAll { $0.id == set.id }
            for index in entry.sets.indices {
                entry.sets[index].setNumber = index + 1
            }
        }
    }

    private func addDropSet(to set: Binding<WorkoutSet>) {
        HapticManager.shared.trigger(.light)
        withAnimation(.snappy) {
            set.wrappedValue.weightsAndReps.append(WeightRep())
        }
    }

    private func removeDrop(_ id: UUID, from set: Binding<WorkoutSet>) {
        HapticManager.shared.trigger(.light)
        withAnimation(.snappy) {
            set.wrappedValue.weightsAndReps.removeAll { $0.id == id }
        }
    }

    private func removeLastDrop(from set: Binding<WorkoutSet>) {
        guard set.wrappedValue.weightsAndReps.count > 1 else { return }
        HapticManager.shared.trigger(.light)
        withAnimation(.snappy) {
            _ = set.wrappedValue.weightsAndReps.popLast()
        }
    }
}

// MARK: - Set row

/// One set: number badge and weight × reps pill fields (plus any drop sets).
/// Empty fields show last session's values as ghost text; ✓ fills them in with one tap.
struct SetRow: View {
    @Binding var set: WorkoutSet
    /// Last session's equivalent set, shown as ghost values
    var previousSet: WorkoutSet? = nil
    /// Which line of the set this row shows: 0 is the set itself, 1+ are its drop sets
    var index: Int = 0
    /// Suggestions are deload values: shown in teal so they're clearly not normal weights
    var isDeloadSuggestion: Bool = false
    @FocusState.Binding var focusedField: Bool

    /// Ghost values are as faint as normal placeholders; deload suggestions keep a hint of teal
    private var ghostColor: Color {
        isDeloadSuggestion ? .recovery.opacity(0.4) : Color(uiColor: .placeholderText)
    }

    /// Nothing entered yet and last session has values to fill it with
    private var canFillFromPrevious: Bool {
        !self.set.hasData && (previousSet?.hasData ?? false)
    }

    private func previousEntry(at index: Int) -> WeightRep? {
        guard let entries = previousSet?.weightsAndReps, index < entries.count else { return nil }
        return entries[index]
    }

    var body: some View {
        HStack(spacing: SetColumns.spacing) {
            if index == 0 {
                setNumberBadge
            } else {
                Image(systemName: "arrow.turn.down.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: SetColumns.number)
                    .accessibilityLabel("Drop set")
            }

            if index < set.weightsAndReps.count {
                let weightRep = $set.weightsAndReps[index]

                PillNumberField(
                    text: Binding(
                        get: { weightRep.wrappedValue.weight == 0 ? "" : TempusFormat.weight(weightRep.wrappedValue.weight) },
                        set: { weightRep.wrappedValue.weight = Double($0.replacingOccurrences(of: ",", with: ".")) ?? 0 }
                    ),
                    placeholder: weightPlaceholder(at: index),
                    placeholderColor: previousEntry(at: index) != nil ? ghostColor : Color(uiColor: .placeholderText),
                    keyboard: .decimalPad,
                    width: SetColumns.weight,
                    accessibilityLabel: index == 0 ? "Set \(set.setNumber) weight" : "Drop \(index) weight",
                    focusedField: $focusedField
                )

                Text("×")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)

                PillNumberField(
                    text: Binding(
                        get: { weightRep.wrappedValue.reps == 0 ? "" : "\(weightRep.wrappedValue.reps)" },
                        set: { weightRep.wrappedValue.reps = Int($0) ?? 0 }
                    ),
                    placeholder: repsPlaceholder(at: index),
                    placeholderColor: previousEntry(at: index) != nil ? ghostColor : Color(uiColor: .placeholderText),
                    keyboard: .numberPad,
                    width: SetColumns.reps,
                    accessibilityLabel: index == 0 ? "Set \(set.setNumber) reps" : "Drop \(index) reps",
                    focusedField: $focusedField
                )
            }

            Spacer(minLength: 0)

            if index == 0 && canFillFromPrevious {
                fillButton
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.vertical, 2)
    }

    private var setNumberBadge: some View {
        Text("\(set.setNumber)")
            .font(.metric(.subheadline))
            .foregroundStyle(.secondary)
            .contentTransition(.numericText(value: Double(set.setNumber)))
            .frame(width: 28, height: 28)
            .background(Circle().fill(Color.insetBackground))
            .frame(width: SetColumns.number)
            .accessibilityLabel("Set \(set.setNumber)")
    }

    /// Fills this set with last session's (or deload) values
    private var fillButton: some View {
        Button(action: fillFromPrevious) {
            Image(systemName: "checkmark.circle")
                .font(.title2)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isDeloadSuggestion ? Color.recovery : Color.accentColor)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(isDeloadSuggestion ? "Use deload values" : "Use last session's values")
    }

    /// Copies last session's weight/reps (including drop sets) into this set
    private func fillFromPrevious() {
        guard let previousSet else { return }
        HapticManager.shared.trigger(.selection)
        withAnimation(.snappy) {
            set.weightsAndReps = previousSet.weightsAndReps.map { WeightRep(weight: $0.weight, reps: $0.reps) }
        }
    }

    private func weightPlaceholder(at index: Int) -> String {
        guard let weight = previousEntry(at: index)?.weight, weight > 0 else { return "kg" }
        return TempusFormat.weight(weight)
    }

    private func repsPlaceholder(at index: Int) -> String {
        guard let reps = previousEntry(at: index)?.reps, reps > 0 else { return "reps" }
        return "\(reps)"
    }
}

// MARK: - Pill number field

/// Large, centred numeric field on a filled pill (no border)
struct PillNumberField: View {
    @Binding var text: String
    let placeholder: String
    let placeholderColor: Color
    let keyboard: UIKeyboardType
    let width: CGFloat
    let accessibilityLabel: String
    @FocusState.Binding var focusedField: Bool

    var body: some View {
        TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(placeholderColor))
            .keyboardType(keyboard)
            .font(.metric(.title3, weight: .semibold))
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .frame(width: width)
            .background(Color.insetBackground, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .focused($focusedField)
            .accessibilityLabel(accessibilityLabel)
    }
}
