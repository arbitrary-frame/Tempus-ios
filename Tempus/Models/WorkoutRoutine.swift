//
//  WorkoutRoutine.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import Foundation
import SwiftData

@Model
final class WorkoutRoutine {
    @Attribute(.unique) var id: UUID
    var name: String
    var routineDescription: String?
    var emoji: String?
    var createdAt: Date
    var updatedAt: Date

    // Ordered array of exercise IDs to preserve exercise order
    // SwiftData @Relationship arrays don't guarantee order across app restarts
    var exerciseIDs: [UUID] = []

    // Relationships
    @Relationship(deleteRule: .nullify)
    var exercises: [Exercise]

    @Relationship(deleteRule: .nullify, inverse: \WorkoutEntry.routine)
    var workouts: [WorkoutEntry]?

    init(name: String, routineDescription: String? = nil, emoji: String? = nil, exercises: [Exercise] = []) {
        self.id = UUID()
        self.name = name
        self.routineDescription = routineDescription
        self.emoji = emoji
        self.exercises = exercises
        self.exerciseIDs = exercises.map(\.id)
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    /// Exercise IDs in the user's chosen order
    var orderedExerciseIDs: [UUID] {
        exerciseIDs.isEmpty ? exercises.map(\.id) : exerciseIDs
    }

    /// Exercises in the user's chosen order
    var orderedExercises: [Exercise] {
        guard !exerciseIDs.isEmpty else { return exercises }
        let byID = Dictionary(exercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return exerciseIDs.compactMap { byID[$0] }
    }

    /// Sets the routine's exercises, keeping the relationship and stored order in sync
    func setExercises(_ newExercises: [Exercise]) {
        exercises = newExercises
        exerciseIDs = newExercises.map(\.id)
        updatedAt = Date()
    }
}