//
//  SaveErrorAlert.swift
//  Tempus
//
//  Shared handling for SwiftData save failures and widget refreshes.
//

import SwiftUI
import WidgetKit

extension View {
    /// Shows an alert whenever `message` is non-nil, then clears it on dismissal.
    /// Used so save failures are never silent.
    func saveErrorAlert(message: Binding<String?>) -> some View {
        alert(
            "Couldn't Save",
            isPresented: Binding(
                get: { message.wrappedValue != nil },
                set: { if !$0 { message.wrappedValue = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your changes have not been saved. Please try again.\n\n\(message.wrappedValue ?? "")")
        }
    }
}

enum WidgetRefresher {
    /// Reload every Tempus widget after workout data or the weekly goal changes
    static func reloadAll() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
