//
//  WorkoutRoutinesListView.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI
import SwiftData

struct WorkoutRoutinesListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutRoutine.name) private var allRoutines: [WorkoutRoutine]
    @AppStorage(RoutineArchive.key) private var archivedRoutinesRaw: String = ""
    @State private var saveErrorMessage: String?
    @State private var showingCreateForm = false
    @State private var showingPresetBrowser = false
    @State private var selectedRoutine: WorkoutRoutine?
    @State private var routineToStart: WorkoutRoutine?
    @State private var pendingStart: PendingWorkoutStart?
    @State private var routineToDelete: WorkoutRoutine?
    @State private var showingDeleteConfirmation = false

    private var routines: [WorkoutRoutine] { RoutineArchive.active(allRoutines, raw: archivedRoutinesRaw) }
    private var archivedCount: Int { RoutineArchive.archived(allRoutines, raw: archivedRoutinesRaw).count }

    var body: some View {
        // Shown inside LibraryView's NavigationStack
        Group {
            Group {
                if routines.isEmpty && archivedCount == 0 {
                    VStack(spacing: 0) {
                        Spacer()

                        VStack(spacing: 24) {
                            ContentUnavailableView {
                                Label("No Routines Yet", systemImage: "arrow.triangle.2.circlepath")
                            } description: {
                                Text("Get started with preset routines or create your own")
                            }

                            VStack(spacing: 12) {
                            Button {
                                showingPresetBrowser = true
                            } label: {
                                HStack {
                                    Image(systemName: "square.grid.3x3.fill")
                                        .symbolRenderingMode(.hierarchical)
                                    Text("Browse Preset Routines")
                                }
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.accentColor)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
                            }

                            Button {
                                showingCreateForm = true
                            } label: {
                                HStack {
                                    Image(systemName: "plus.circle")
                                        .symbolRenderingMode(.hierarchical)
                                    Text("Create Routine")
                                }
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.cardBackground)
                                .clipShape(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
                            }
                        }
                        .padding(.horizontal, 40)
                        }

                        Spacer()
                        Spacer()
                    }
                } else {
                    List {
                        // Archive entry point, matching the Exercises tab
                        if archivedCount > 0 {
                            Section {
                                NavigationLink(destination: ArchivedRoutinesView()) {
                                    HStack {
                                        Image(systemName: "archivebox")
                                            .font(.title3)
                                            .symbolRenderingMode(.hierarchical)
                                            .foregroundStyle(.secondary)
                                        Text("Archived")
                                            .font(.headline)
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        Text("\(archivedCount)")
                                            .font(.subheadline)
                                            .foregroundStyle(.tertiary)
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }

                        ForEach(routines) { routine in
                            Button {
                                selectedRoutine = routine
                            } label: {
                                RoutineRowView(routine: routine)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(
                                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                                    .fill(Color.cardBackground)
                                    .padding(.vertical, 4)
                            )
                            .listRowSeparator(.hidden)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    routineToDelete = routine
                                    showingDeleteConfirmation = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }

                                Button {
                                    archive(routine)
                                } label: {
                                    Label("Archive", systemImage: "archivebox")
                                }
                                .tint(.gray)

                                Button {
                                    if ActiveWorkoutStore.shared.draft != nil {
                                        pendingStart = PendingWorkoutStart { routineToStart = routine }
                                    } else {
                                        routineToStart = routine
                                    }
                                } label: {
                                    Label("Start", systemImage: "play.fill")
                                }
                                .tint(.accent)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .saveErrorAlert(message: $saveErrorMessage)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showingCreateForm = true
                        } label: {
                            Label("Create Routine", systemImage: "plus.circle")
                        }

                        Divider()

                        Button {
                            showingPresetBrowser = true
                        } label: {
                            Label("Add from Presets", systemImage: "square.grid.3x3.fill")
                        }
                    } label: {
                        Image(systemName: "plus")
                            .accessibilityLabel("Add routine")
                    }
                }
            }
            .sheet(isPresented: $showingCreateForm) {
                WorkoutRoutineFormView()
            }
            .sheet(isPresented: $showingPresetBrowser) {
                PresetRoutinesBrowserView()
            }
            .sheet(item: $selectedRoutine) { routine in
                WorkoutRoutineFormView(routine: routine)
            }
            .fullScreenCover(item: $routineToStart) { routine in
                WorkoutLoggingView(routine: routine)
            }
            .activeWorkoutConflictAlert(pending: $pendingStart)
            .alert("Delete this routine?", isPresented: $showingDeleteConfirmation) {
                Button("Delete", role: .destructive) {
                    confirmDelete()
                }
                Button("Cancel", role: .cancel) {
                    routineToDelete = nil
                }
            } message: {
                Text("This action cannot be undone. The exercises in this routine will not be affected.")
            }
        }
    }

    private func archive(_ routine: WorkoutRoutine) {
        HapticManager.shared.trigger(.success)
        withAnimation(.snappy) {
            archivedRoutinesRaw = RoutineArchive.setting(true, for: routine.id, raw: archivedRoutinesRaw)
        }
    }

    private func confirmDelete() {
        guard let routine = routineToDelete else { return }
        let routineID = routine.id
        modelContext.delete(routine)
        if let error = modelContext.saveOrRollback() {
            saveErrorMessage = error
            HapticManager.shared.trigger(.error)
            return
        }
        archivedRoutinesRaw = RoutineArchive.setting(false, for: routineID, raw: archivedRoutinesRaw)
        HapticManager.shared.trigger(.success)
        routineToDelete = nil
    }
}

struct RoutineRowView: View {
    let routine: WorkoutRoutine

    var body: some View {
        HStack(spacing: 12) {
            // Show emoji icon or default icon
            if let emoji = routine.emoji, !emoji.isEmpty {
                Text(emoji)
                    .font(.title2)
                    .frame(width: 44, height: 44)
                    .background(Color.insetBackground, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            } else {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .background(Color.insetBackground, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(routine.name)
                    .font(.headline)

                HStack {
                    Image(systemName: "figure.mixed.cardio")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("\(!routine.exerciseIDs.isEmpty ? routine.exerciseIDs.count : routine.exercises.count) exercises")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let description = routine.routineDescription, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    WorkoutRoutinesListView()
        .modelContainer(for: [Exercise.self, WorkoutRoutine.self, WorkoutEntry.self])
}