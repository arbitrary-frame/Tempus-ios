//
//  WorkoutExerciseData.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import Foundation

// Codable struct for embedded exercise data in WorkoutEntry
// This preserves historical data even if the Exercise is modified or deleted
struct WorkoutExerciseData: Codable, Identifiable {
    private(set) var id: UUID
    let exerciseID: UUID
    let exerciseName: String
    let isUnilateral: Bool // Preserved for accurate volume calculations (single limb exercises)
    var sets: [WorkoutSet]
    var notes: String?

    init(exerciseID: UUID, exerciseName: String, isUnilateral: Bool = false, sets: [WorkoutSet] = [], notes: String? = nil) {
        self.id = UUID()
        self.exerciseID = exerciseID
        self.exerciseName = exerciseName
        self.isUnilateral = isUnilateral
        self.sets = sets
        self.notes = notes
    }

    // Custom decoding to handle missing isUnilateral in old data
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.exerciseID = try container.decode(UUID.self, forKey: .exerciseID)
        self.exerciseName = try container.decode(String.self, forKey: .exerciseName)
        self.isUnilateral = try container.decodeIfPresent(Bool.self, forKey: .isUnilateral) ?? false
        self.sets = try container.decode([WorkoutSet].self, forKey: .sets)
        self.notes = try container.decodeIfPresent(String.self, forKey: .notes)
    }

    private enum CodingKeys: String, CodingKey {
        case id, exerciseID, exerciseName, isUnilateral, sets, notes
    }

    /// Copy with an updated name and/or unilateral flag, keeping the same ID and sets
    func updating(exerciseName: String? = nil, isUnilateral: Bool? = nil) -> WorkoutExerciseData {
        var copy = WorkoutExerciseData(
            exerciseID: exerciseID,
            exerciseName: exerciseName ?? self.exerciseName,
            isUnilateral: isUnilateral ?? self.isUnilateral,
            sets: sets,
            notes: notes
        )
        copy.id = id
        return copy
    }

    /// All weight/rep entries across every set (including drop sets)
    var allWeightReps: [WeightRep] {
        sets.flatMap(\.weightsAndReps)
    }

    /// Total volume (weight × reps) for this exercise.
    /// Unilateral exercises log the weight for one side, so volume is doubled.
    var volume: Double {
        let multiplier = isUnilateral ? 2.0 : 1.0
        return allWeightReps.reduce(0) { $0 + $1.weight * Double($1.reps) } * multiplier
    }
}

struct WorkoutSet: Codable, Identifiable {
    let id: UUID
    var setNumber: Int
    var weightsAndReps: [WeightRep]
    /// Ticked off while logging. Sets saved before this existed decode as completed.
    var isCompleted: Bool

    init(setNumber: Int, weightsAndReps: [WeightRep] = [], isCompleted: Bool = false) {
        self.id = UUID()
        self.setNumber = setNumber
        self.weightsAndReps = weightsAndReps
        self.isCompleted = isCompleted
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.setNumber = try container.decode(Int.self, forKey: .setNumber)
        self.weightsAndReps = try container.decode([WeightRep].self, forKey: .weightsAndReps)
        self.isCompleted = try container.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? true
    }

    private enum CodingKeys: String, CodingKey {
        case id, setNumber, weightsAndReps, isCompleted
    }

    /// Anything entered for this set (main set or a drop)
    var hasData: Bool {
        weightsAndReps.contains { $0.weight > 0 || $0.reps > 0 }
    }
}

struct WeightRep: Codable, Identifiable {
    let id: UUID
    var weight: Double // in kg, supports decimals (0.5kg increments)
    var reps: Int

    init(weight: Double = 0, reps: Int = 0) {
        self.id = UUID()
        self.weight = weight
        self.reps = reps
    }
}