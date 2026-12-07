//
//  DeloadService.swift
//  Tempus
//
//  Deload weeks: a planned week of reduced training stress (lighter weights,
//  fewer sets) to shed accumulated fatigue. Weeks are stored as week-start
//  dates in UserDefaults, so no database changes are needed.
//
//  Defaults follow common practice in strength sports: deload roughly every
//  5–6 weeks, keep the same training days, cut sets by about half and weight
//  by ~10–20%, and stop further from failure.
//

import Foundation

enum DeloadKey {
    /// Comma-separated week-start dates ("yyyy-MM-dd") marked as deload weeks
    static let weeks = "deloadWeeks"
    /// Percentage of normal working weight suggested during a deload
    static let weightPercent = "deloadWeightPercent"
}

enum DeloadService {

    // MARK: - Tuning

    /// The home prompt appears in the 6th week without a deload, and stays until one is done
    static let weeksBeforeSuggestion = 6
    static let defaultWeightPercent = 85
    static let weightPercentOptions = [70, 75, 80, 85, 90]

    // MARK: - Week Storage

    private static let keyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// Storage key for the week containing `date`
    static func weekKey(for date: Date, calendar: Calendar = .current) -> String {
        keyFormatter.string(from: calendar.startOfWeek(for: date))
    }

    static func weekKeys(from raw: String) -> Set<String> {
        Set(raw.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
    }

    static func rawValue(from keys: Set<String>) -> String {
        keys.sorted().joined(separator: ",")
    }

    /// Week-start dates of all marked deload weeks
    static func deloadWeekStarts(from raw: String) -> [Date] {
        weekKeys(from: raw).compactMap { keyFormatter.date(from: $0) }.sorted()
    }

    static func isDeloadWeek(_ date: Date, raw: String) -> Bool {
        weekKeys(from: raw).contains(weekKey(for: date))
    }

    /// Returns the updated stored value with the week containing `date` marked or unmarked
    static func settingDeload(_ isDeload: Bool, forWeekOf date: Date, raw: String) -> String {
        var keys = weekKeys(from: raw)
        let key = weekKey(for: date)
        if isDeload { keys.insert(key) } else { keys.remove(key) }
        return rawValue(from: keys)
    }

    // MARK: - Suggestion

    /// Weeks of training since the last deload, counting the current week.
    /// With no deload yet, counts from the week of the first workout. Nil if there's no history.
    static func weeksWithoutDeload(raw: String, firstWorkoutDate: Date?, now: Date = Date(), calendar: Calendar = .current) -> Int? {
        let currentWeek = calendar.startOfWeek(for: now)

        if let lastDeload = deloadWeekStarts(from: raw).filter({ $0 <= currentWeek }).last {
            // Weeks after the deload week, up to and including this one
            return calendar.dateComponents([.weekOfYear], from: lastDeload, to: currentWeek).weekOfYear
        }

        guard let firstWorkoutDate else { return nil }
        let firstWeek = calendar.startOfWeek(for: firstWorkoutDate)
        guard let elapsed = calendar.dateComponents([.weekOfYear], from: firstWeek, to: currentWeek).weekOfYear else {
            return nil
        }
        return elapsed + 1
    }

    /// True from the 6th week without a deload until the current week is marked as one
    static func shouldSuggestDeload(raw: String, firstWorkoutDate: Date?, now: Date = Date()) -> Bool {
        guard !isDeloadWeek(now, raw: raw),
              let weeks = weeksWithoutDeload(raw: raw, firstWorkoutDate: firstWorkoutDate, now: now) else {
            return false
        }
        return weeks >= weeksBeforeSuggestion
    }

    /// The most recent deload week that has started, if any
    static func lastDeloadWeek(raw: String, now: Date = Date()) -> Date? {
        let currentWeek = Calendar.current.startOfWeek(for: now)
        return deloadWeekStarts(from: raw).filter { $0 <= currentWeek }.last
    }

    // MARK: - Deload Numbers

    /// Suggested deload weight: `percent` of the normal weight, rounded down to
    /// the nearest 2.5kg (or 0.5kg for light weights so small dumbbells don't round to zero)
    static func deloadWeight(from weight: Double, percent: Int) -> Double {
        guard weight > 0 else { return 0 }
        let reduced = weight * Double(percent) / 100
        let increment = reduced >= 10 ? 2.5 : 0.5
        return max(increment, (reduced / increment).rounded(.down) * increment)
    }

    /// Suggested number of sets during a deload: about half, rounded up
    static func deloadSetCount(from previousSetCount: Int) -> Int {
        max(1, Int((Double(previousSetCount) / 2).rounded(.up)))
    }

    /// A previous set scaled down to deload weights (reps unchanged)
    static func deloadSet(from set: WorkoutSet, percent: Int) -> WorkoutSet {
        WorkoutSet(
            setNumber: set.setNumber,
            weightsAndReps: set.weightsAndReps.map {
                WeightRep(weight: deloadWeight(from: $0.weight, percent: percent), reps: $0.reps)
            }
        )
    }
}
