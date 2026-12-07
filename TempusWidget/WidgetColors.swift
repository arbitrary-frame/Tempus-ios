//
//  WidgetColors.swift
//  TempusWidget
//

import SwiftUI

extension Color {
    /// Tempus orange for widgets. Widget extensions don't apply the app's global accent
    /// colour (`Color.accentColor` falls back to system blue), so read the asset directly.
    static let widgetAccent = Color("AccentColor")
}
