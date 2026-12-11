//
//  RoutineArchive.swift
//  Tempus
//
//  Archived routines: hidden from the Routines list and from every "start from routine"
//  picker, but kept (with their history) and restorable from the Archived screen.
//  Stored as routine IDs in UserDefaults so the database schema doesn't change.
//

import Foundation

enum RoutineArchive {
    /// Comma-separated routine UUID strings
    static let key = "archivedRoutineIDs"

    static func ids(from raw: String) -> Set<String> {
        Set(raw.split(separator: ",").map(String.init))
    }

    static func rawValue(from ids: Set<String>) -> String {
        ids.sorted().joined(separator: ",")
    }

    static func isArchived(_ routine: WorkoutRoutine, raw: String) -> Bool {
        ids(from: raw).contains(routine.id.uuidString)
    }

    /// Returns the updated stored value with the routine archived or restored
    static func setting(_ archived: Bool, for routineID: UUID, raw: String) -> String {
        var current = ids(from: raw)
        if archived { current.insert(routineID.uuidString) } else { current.remove(routineID.uuidString) }
        return rawValue(from: current)
    }

    /// Routines that can be started (not archived)
    static func active(_ routines: [WorkoutRoutine], raw: String) -> [WorkoutRoutine] {
        let archived = ids(from: raw)
        return routines.filter { !archived.contains($0.id.uuidString) }
    }

    static func archived(_ routines: [WorkoutRoutine], raw: String) -> [WorkoutRoutine] {
        let archived = ids(from: raw)
        return routines.filter { archived.contains($0.id.uuidString) }
    }
}
