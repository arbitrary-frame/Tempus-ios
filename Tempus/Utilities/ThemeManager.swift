//
//  ThemeManager.swift
//  Tempus
//
//  Created by Ronak Pattani on 30/09/2025.
//

import SwiftUI

/// Appearance options. `.system` follows the device's Light/Dark setting.
enum AppTheme: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// Manages app-wide theme preferences
@MainActor
@Observable
final class ThemeManager {
    private static let themeKey = "appTheme"
    private static let legacyDarkModeKey = "isDarkMode"

    var theme: AppTheme {
        didSet {
            UserDefaults.standard.set(theme.rawValue, forKey: Self.themeKey)
        }
    }

    /// nil means follow the system appearance
    var colorScheme: ColorScheme? { theme.colorScheme }

    init() {
        let defaults = UserDefaults.standard
        if let stored = defaults.string(forKey: Self.themeKey), let theme = AppTheme(rawValue: stored) {
            self.theme = theme
        } else if let legacyDarkMode = defaults.object(forKey: Self.legacyDarkModeKey) as? Bool {
            // Preserve the choice made with the old Dark Mode toggle
            self.theme = legacyDarkMode ? .dark : .light
        } else {
            self.theme = .system
        }
    }
}
