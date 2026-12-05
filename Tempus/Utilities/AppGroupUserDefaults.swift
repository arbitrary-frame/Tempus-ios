//
//  AppGroupUserDefaults.swift
//  Tempus
//
//  Created by Ronak Pattani on 01/10/2025.
//
//  Shared between the app and widget targets.
//

import Foundation

/// App Group configuration shared by the app and widget extension.
/// Dev and production builds use separate App Groups and databases.
enum AppGroup {
    #if DEVELOPMENT
    static let identifier = "group.tempus.dev"
    static let databaseName = "dev-database.store"
    #else
    static let identifier = "group.tempus.prod"
    static let databaseName = "production-database.store"
    #endif

    /// The App Group container directory, or nil if the entitlement is missing
    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }

    /// Location of the shared SwiftData store
    static var databaseURL: URL? {
        containerURL?.appendingPathComponent(databaseName)
    }
}

/// Keys for settings stored in the shared App Group UserDefaults
enum SharedDefaultsKey {
    static let weeklyWorkoutGoal = "weeklyWorkoutGoal"
}

extension UserDefaults {
    /// UserDefaults shared between the app and widgets.
    /// Use with `@AppStorage(SharedDefaultsKey.weeklyWorkoutGoal, store: .shared)` in views.
    static let shared: UserDefaults = UserDefaults(suiteName: AppGroup.identifier) ?? .standard

    /// The user's weekly workout goal (defaults to 3)
    var weeklyWorkoutGoal: Int {
        let value = integer(forKey: SharedDefaultsKey.weeklyWorkoutGoal)
        return value > 0 ? value : 3
    }
}

extension Calendar {
    /// Start of the week containing `date`, respecting the calendar's first weekday
    func startOfWeek(for date: Date) -> Date {
        let components = dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return self.date(from: components) ?? startOfDay(for: date)
    }
}
