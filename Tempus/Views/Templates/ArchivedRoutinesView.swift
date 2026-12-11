//
//  ArchivedRoutinesView.swift
//  Tempus
//
//  Routines that have been archived: hidden from the Routines list and the start
//  pickers. Swipe to unarchive (or delete).
//

import SwiftUI
import SwiftData

struct ArchivedRoutinesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutRoutine.name) private var allRoutines: [WorkoutRoutine]
    @AppStorage(RoutineArchive.key) private var archivedRoutinesRaw: String = ""
    @State private var selectedRoutine: WorkoutRoutine?
    @State private var routineToDelete: WorkoutRoutine?
    @State private var saveErrorMessage: String?

    private var archivedRoutines: [WorkoutRoutine] {
        RoutineArchive.archived(allRoutines, raw: archivedRoutinesRaw)
    }

    var body: some View {
        Group {
            if archivedRoutines.isEmpty {
                ContentUnavailableView {
                    Label("No Archived Routines", systemImage: "archivebox")
                } description: {
                    Text("Routines you archive will appear here")
                }
            } else {
                List {
                    Section {
                        ForEach(archivedRoutines) { routine in
                            Button {
                                selectedRoutine = routine
                            } label: {
                                RoutineRowView(routine: routine)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button {
                                    unarchive(routine)
                                } label: {
                                    Label("Unarchive", systemImage: "arrow.uturn.backward")
                                }
                                .tint(.positive)

                                Button(role: .destructive) {
                                    routineToDelete = routine
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .contextMenu {
                                Button {
                                    unarchive(routine)
                                } label: {
                                    Label("Unarchive", systemImage: "arrow.uturn.backward")
                                }
                            }
                        }
                    } footer: {
                        Text("Archived routines don't appear when starting a workout. Your past workouts are unaffected.")
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Archived Routines")
        .navigationBarTitleDisplayMode(.inline)
        .saveErrorAlert(message: $saveErrorMessage)
        .sheet(item: $selectedRoutine) { routine in
            WorkoutRoutineFormView(routine: routine)
        }
        .alert(
            "Delete this routine?",
            isPresented: Binding(get: { routineToDelete != nil }, set: { if !$0 { routineToDelete = nil } })
        ) {
            Button("Delete", role: .destructive) { confirmDelete() }
            Button("Cancel", role: .cancel) { routineToDelete = nil }
        } message: {
            Text("This action cannot be undone. The exercises in this routine will not be affected.")
        }
    }

    private func unarchive(_ routine: WorkoutRoutine) {
        HapticManager.shared.trigger(.success)
        withAnimation(.snappy) {
            archivedRoutinesRaw = RoutineArchive.setting(false, for: routine.id, raw: archivedRoutinesRaw)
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
