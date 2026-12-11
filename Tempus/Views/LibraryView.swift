//
//  LibraryView.swift
//  Tempus
//
//  Routines and Exercises under one tab: both are visited rarely (routines are started
//  from the Workouts tab, lift progress lives in Progress → Lifts), so they share a
//  tab behind a segmented toggle.
//

import SwiftUI

enum LibrarySection: String, CaseIterable, Identifiable {
    case routines = "Routines"
    case exercises = "Exercises"
    var id: Self { self }
}

struct LibraryView: View {
    @Binding var section: LibrarySection
    @Binding var showPresetBrowserFromOnboarding: Bool

    var body: some View {
        NavigationStack {
            Group {
                switch section {
                case .routines:
                    WorkoutRoutinesListView()
                case .exercises:
                    ExercisesListView(showPresetBrowserFromOnboarding: $showPresetBrowserFromOnboarding)
                }
            }
            .background(Color.appBackground)
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // The toggle stands in for the title; the tab already says Library
                ToolbarItem(placement: .principal) {
                    Picker("Section", selection: $section) {
                        ForEach(LibrarySection.allCases) { section in
                            Text(section.rawValue).tag(section)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 240)
                }
            }
        }
    }
}
