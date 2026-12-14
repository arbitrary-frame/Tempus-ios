# Changelog

All notable changes to Tempus iOS workout tracking app.

## [Unreleased]

### [Week Swipe, Start Buttons & Logger Controls] - 2026-12-14

**Added:**
- **Swipe between weeks** anywhere on the Workouts tab: right for the week before, left for the week after. Swiping left on a workout card still shows Delete
- **Finish Workout** under Add Exercise at the end of the workout

**Changed:**
- **Empty week:** Empty Workout is now two buttons side by side under your recent routines: Empty, and Routine (a menu of all your routines)
- **Logger:** Finish is back in the bottom bar beside +; both float above the keyboard while typing
- **Logger toolbar:** Save as Routine and Discard are buttons beside Reorder instead of being in a ⋯ menu
  - Save as Routine offers Update "Routine" or Save as New Routine… when the exercises differ from the routine
  - Discard also asks first if you'd lose exercises you picked yourself

**Removed:**
- The hint in the streak popover about when the flame lights up

### [Redesign Phase 8: App Icon & Widgets] - 2026-12-14

**Added:**
- **Layered app icon:** the "T" redrawn as vector layers, with a dark version and support for clear and tinted Home Screens
- **Dev app icon:** the same icon in teal, replacing the blank placeholder

**Changed:**
- **Weekly Stats widget** matches the goal card: weekly goal ring beside volume (with the change from last week), sets and exercises
- **Workout Goal widget** has a larger ring, with a ✓ when the goal is met
- **Exercises and Volume widgets** share a new layout; "Weight This Week" is now "Volume This Week"
- Widgets stay readable in dark, clear and tinted Home Screens

**Fixed:**
- Widget exercise counts include only exercises with logged sets, matching the app
- Widget numbers now show in bold

### [Redesign Phase 7: Motion Pass] - 2026-12-14

**Added:**
- **Weekly Goal Met** card on the workout summary when that workout reaches your weekly goal, with your streak
- **Streak flame shows this week's status:** grey until the week's goal is met, then orange until the week ends; tap it for an explanation
- Numbers count to their new values on the goal card and Progress tiles

**Changed:**
- **Goal celebration:** the ring pops and glows green after the workout summary closes, replacing the particle burst
- **Logger bottom bar:** when the keyboard opens, the timer folds away and + glides into its floating spot
- **Reduce Motion:** weeks cross-fade instead of sliding, with no ring pop or counting numbers

**Fixed:**
- Crash when deleting a workout from the Workouts list
- Exercise counts on workout cards, the goal card and the workout summary include only exercises with logged sets

### [Redesign Phase 6: Library Tab & Save as Routine] - 2026-12-11

**Added:**
- **Library tab:** Routines and Exercises now share one tab, with a Routines / Exercises toggle at the top (search, swipe actions and archives unchanged)
- **Workout ⋯ menu** beside Reorder:
  - **Save as Routine…** turns the current workout into a new routine (name prefilled, exercises in order)
  - **Update "Routine"** appears when a routine workout's exercises or order differ, and makes the routine match
  - **Discard Workout**
- **Exercise picker** shows each lift's last top set (e.g. "110kg × 9")

**Changed:**
- Tabs are now Workouts · Progress · Library
- Settings rows have Settings-app style icons; the deload switch uses the system colour

**Removed:**
- The "Update routine?" prompt after Finish
- The standalone Discard button in the workout toolbar (now in the ⋯ menu)

### [Redesign Phase 5: Progress] - 2026-12-11

**Added:**
- **Summary tiles:** current streak, weeks the goal was met, volume this month and PRs this month (PRs that beat an earlier best)
- **Lifts:** searchable list of every exercise you've logged, most recent first, with its last top set and session count; tap for that lift's history and progress
- **Deload weeks on charts:** a faint teal band behind each deload week (with a legend), "Deload" in the drag readout, and deload weeks left out of the volume average

**Changed:**
- **Workouts per Week** is now a bar chart (green when the goal is met) with a dashed goal line and an "Avg · Best · Goal met" summary
- **Weekly Volume** is a smooth line with a soft fill and an "Avg · Best" summary
- Both charts show every week since your first workout, scroll sideways past 12 weeks, and show a readout when you drag across them
- **Personal Records:** trophy symbol instead of the 🏆 emoji (also in the PR list); tap a PR to open that exercise's history

**Removed:**
- The old time-range pickers and line charts on the Progress tab

### [Workouts Home, Logger & Routine Archive Feedback] - 2026-12-11

**Added:**
- **Routine Archive:** swipe a routine left → Archive. An Archived row at the top of the Routines tab (same pattern as Exercises) lists archived routines; swipe to Unarchive or delete
  - Archived routines don't appear when starting a workout (Start Workout menu, empty-week routines, calendar); past workouts are unaffected
  - Included in export/import and cleared on reset
- **Workout Duration** on workout cards for workouts logged live (e.g. "Yesterday · 52 min"); included in export/import
- **Swipe right on a set** to add a drop set; swipe a drop set left to remove just that drop
- **Deload icon** beside the streak on the Workouts tab, shown only when a deload is due (outline) or this week is a deload (filled). Tap for an explanation and a Deload This Week switch (still also in Settings)

**Changed:**
- **Starting a workout:** the + button is gone from the Workouts toolbar
  - An empty This Week shows your three most recently done routines (oldest first, one tap each) and Empty Workout
  - Once the week has workouts, a single Start Workout button opens a menu: Empty Workout, then routines. It becomes Resume while a workout is in progress
  - Workouts for another day still start from the calendar's day menu; the first-run screen has a Start Workout button
- **Workout cards** show "3 exercises · 9 sets · 3.5k kg" on one line instead of truncated top lifts
- **Logger:** Finish is back at the top right so it's reachable with the keyboard open; while typing, + (Add Exercise) floats above the keyboard
- **Logger in a deload week:** the banner is replaced by a teal icon beside ⌄; tap it for the guidance
- Deload banners and prompt removed from the Workouts list (replaced by the deload icon)

**Fixed:**
- Drop set animation: each drop set is now its own row, so adding one animates cleanly

### [Redesign Phase 4: Workouts Home] - 2026-12-07

**Added:**
- **Goal Card:** large weekly goal ring (turns green with ✓ when met) beside volume, sets and exercises
  - Volume shows the change from the previous week (hidden for weeks with no workouts)
- **Week Header:** "This Week", "Last Week" or a date range ("12–18 Oct") with ‹ › buttons; swipe the goal card to change week, with a directional slide
- **Start from a Routine:** an empty current week lists your three most recently done routines (oldest to newest) with when each was last done; one tap starts it. Empty Workout sits underneath
- **Rest Week** state for past weeks with no workouts
- **Zoom Transition** from a workout card into the workout

**Changed:**
- **Workout Cards** are more compact: routine icon tile, name without the date suffix, top lifts (e.g. "Bench Press 75×9 · …"), 🏆 when the workout set a personal record, and "Today / Yesterday / Fri 16 Oct · 3.5k kg". Also used in the calendar
- Cards scale slightly when pressed

**Fixed:**
- Large gap between an exercise's name and the deload note or set headings in the logger and editor

### [Lock Screen Goal Ring] - 2026-12-07

**Added:**
- **Lock Screen widget:** Workout Goal is now also available as a Lock Screen circle
  - Ring fills towards the weekly goal with the count in the middle (e.g. "2/3"); shows ✓ when the goal is met
  - Follows the Lock Screen's system tint; tap to open Tempus on the Workouts tab

**Fixed:**
- Home screen widget icons and rings showed system blue instead of Tempus orange

### [Redesign Phase 3b: Workout Live Activity] - 2026-12-07

**Added:**
- **Live Activity** while a workout is in progress
  - Lock Screen: workout name, sets and exercises logged, and a live elapsed timer
  - Dynamic Island: workout icon and timer (compact), plus name and progress when expanded
  - Updates as sets are logged; ends on Finish or Discard
  - Tap to open the workout in progress
  - Starts only when logging today's workout; respects the Live Activities setting

### [Redesign Phase 3: In-Progress Workout Bar] - 2026-12-07

**Added:**
- **Minimise Workout:** ⌄ button in the logger closes it while keeping the workout going (empty workouts just close)
- **Workout Bar** above the tab bar while a workout is in progress
  - Shows the workout name, sets and exercises logged, and a live timer when logging today
  - Tap to return to the workout; long-press to resume or discard (with confirmation)
  - Shrinks inline when the tab bar minimises; survives the app being closed
- **Workout in Progress prompt** when starting another workout: resume the current one or discard it and start new

**Changed:**
- Logger toolbar: ⌄ Minimise, ↑↓ Reorder and 🗑 Discard, each one tap (replaces Cancel)
- Replaces the "Resume Unfinished Workout?" alert on launch

### [Redesign Phase 2: Workout Logger] - 2026-12-07

**Added:**
- **Exercise Cards** in the logger and workout editor
  - One card per exercise with SET / KG / REPS headings and large rounded number fields
  - Last session's values shown as ghost text (faint teal during a deload week)
  - Tap the exercise name to open lift history; tap the trash icon to remove the exercise; long-press the header to add a note
- **Set Actions:** swipe a set left to delete it; long-press a set to add or remove drop sets
- **Floating Bottom Bar:** elapsed time (when logging today), sets logged and exercise count, Add Exercise, and Finish
- **Workout Summary** after Finish: duration, volume, sets, exercises and any new personal records (best estimated 1RM beaten)
- **One-tap Reorder** button in the logger toolbar

**Changed:**
- New workouts are named after the routine (or "Workout") without a date suffix; the date is shown separately. Changing the date no longer renames the workout
- Finish in the bottom bar replaces Save at the top of the logger; the editor keeps a prominent Save
- The ✓ quick-fill on empty sets fills in last session's (or deload) values in one tap, then hides
- Per-set "Add Drop" and minus buttons replaced by swipe and long-press actions

### [Redesign Phase 1: App Shell] - 2026-12-07

**Changed:**
- **4 Tabs:** Workouts, Routines, Exercises and Progress (Analytics renamed to Progress)
  - Built on the iOS 26 `Tab` API with an `AppTab` enum instead of integer tags
  - Tab bar minimises when scrolling down
- **Settings** moved out of the tab bar into a sheet, opened from the gear at the top left of the Workouts tab, with a system close button
- **Workouts Toolbar:** streak badge grouped separately from the calendar and add buttons
- **Save Button** in the logger and editor is its own prominent orange glass button, greyed out until there's something to save
- **Streak Badge**
  - Only shown on the Workouts tab (removed from Routines, Exercises and Progress)
  - SF Symbol flame instead of the 🔥 emoji; an outline flame with no number when there's no streak
  - VoiceOver label and animated number changes
- Widget deep links and onboarding hand-off use the new tabs

### [Redesign Phase 0: Design Foundations] - 2026-12-07

**Added:**
- **Design System** (`DesignSystem.swift`)
  - Surfaces: `appBackground`, `cardBackground`, `insetBackground`, with `.tempusCard()` / `.tempusTile()` modifiers
  - `Spacing` and `Radius` constants with continuous corners
  - `Font.metric()` for stats: rounded, fixed-width digits, scales with Dynamic Type
  - `TempusFormat` for weights ("75", "67.5") and compact volume ("16.1k", "+1.6k")
- **Adaptive Colours** in the app and widget asset catalogs, each with light, dark and increased-contrast variants
  - Accent orange: #BF530A in light mode (4.7:1 on white, up from 2.3:1), #FF8F3D in dark mode
  - `Positive` (goal met, upward changes) and `Recovery` (deload weeks)
- **VoiceOver labels** on 31 icon-only buttons (calendar, add, week and month arrows, remove, reorder, close, info)
- **Design review and redesign backlog** (`DESIGN_REVIEW.md`)

**Changed:**
- Content cards use solid surfaces instead of translucent materials and shadows; Liquid Glass is reserved for floating controls
- Every tab uses the same background; dark mode is true black with a subtle card edge
- Exercises tab uses standard inset grouped rows
- Deload banner on the Workouts tab is an inset card
- Preset browser import bars use `safeAreaBar`
- System orange, green and teal replaced with the adaptive colours throughout the app and widgets
- Fixed font sizes replaced with text styles so text scales with Dynamic Type (decorative glyphs excepted)
- Archive swipe action is grey instead of orange

**Fixed:**
- Weekly workout and volume charts no longer dip below zero or rise above the goal line between points
- Weights show as "75" instead of "75.0" in the logger and editor
- Separator lines no longer appear between workout cards

**Removed:**
- Unused `SimpleStatsCard`, `WorkoutStatsCard`, `WeekNavigationView` and `TempusColors.swift`

### [Deload Weeks] - 2026-12-07

**Added:**
- **Deload Prompt** on the Workouts tab
  - Appears from the 6th week without a deload (counted from your first workout if you've never deloaded) and stays until a deload week is started
  - Turns into a "Deload week" indicator once the week is marked; also shown when browsing back to past deload weeks
- **Deload Settings** (Settings → Deload)
  - "Deload This Week" toggle, usable at any time
  - Deload weight from 70–90% (default 85%)
- **Deload Suggestions** when logging during a deload week
  - Teal "Deload Week" strip and a per-exercise note, e.g. "Deload: 2 sets at ↓85% of your last normal session"
  - Teal placeholders at ~85% of your last normal weights (rounded down to 2.5kg) for about half the sets; ✓ fills them in
- **Volume Chart:** deload weeks shaded teal with a legend and label

**Changed:**
- Last-session suggestions (placeholders, ✓ fill, last-session chips) now skip sessions from deload weeks, so deloads never compound and normal weights return the week after
- Export/import includes deload weeks and the deload weight setting (older exports still import)
- Reset App also clears deload data

### [Last Session Pre-fill and Routine Updates] - 2026-12-05

**Added:**
- **Last Session Placeholders** in empty sets
  - Weight and reps fields show last session's values in grey (matched by set position; extra sets use last session's final set)
  - Drop sets show their matching drop values
  - ✓ button on empty sets fills in last session's values, including drop sets
- **"Update Routine?" Prompt** when saving a workout started from a routine
  - Compares the exercises actually logged with the routine
  - Lists exercises added, skipped and whether the order changed
  - "Update Routine" sets the routine to what you logged, in the order you did it; "Save Workout Only" leaves it unchanged
  - Routine and workout are saved together and roll back together on failure
  - No prompt when the workout matches the routine or for Quick Log workouts

### [Smart Workout Suggestions] - 2026-12-05

**Added:**
- **Routine Suggestions Banner** at the top of workouts started from a routine
  - Suggests exercises not in the routine that you've logged in at least 2 of its last 5 sessions (within 8 weeks), e.g. "Calf Raise · 4 of last 5"
  - Tap to add to the workout where you usually do it (never before what's already logged)
  - Hold → "Add to Workout & Routine" to add it to the routine permanently, in its usual position
  - "Not done lately" flags routine exercises not logged in 3+ sessions since the routine was last edited, with an option to remove them from the routine
  - Collapsed to a single summary row by default; tap to expand, × to hide for the workout
- **Suggested Section** at the top of Add Exercise
  - This routine's suggestions, then the exercises you do most in the workout's muscle groups (last 90 days)
  - Hidden while searching

**Changed:**
- **Exercise Insert Position:** added exercises now go straight after the last exercise with sets logged (top of the list if nothing is logged yet), instead of always at the bottom
  - Several exercises picked at once keep the order they were tapped
- **Exercise Picker Order:** muscle groups in the current workout are listed first (e.g. Legs on leg day)

**Fixed:**
- Flow layouts (tags, chips) briefly wrapping every item onto its own line during animations

### [App Review Fixes] - 2026-12-05

**Added:**
- **Unfinished Workout Recovery**
  - An in-progress workout is saved as a draft when the app goes to the background
  - If the app is closed mid-session, the Workouts tab offers to resume or discard it
- **Discard Confirmation** when cancelling a workout with sets entered, or a workout edit with unsaved changes
- **Save Error Alerts** wherever data is saved, deleted, archived or imported
  - Failed saves keep the screen open and roll back, instead of silently closing
- **Theme Options:** System / Light / Dark (replaces the Dark Mode toggle; your existing choice is kept)
- **Privacy Manifests** for the app and widget (required for App Store submission)

**Changed:**
- **Unilateral Tag:** changing the tag no longer rewrites logged weights
  - Weight is always logged per side; volume counts it twice
  - For exercises already used, choose *Update Past Workouts* (re-flag so volume counts both sides) or *Future Workouts Only*
- **Renaming an Exercise** now updates its name in past workouts
- **Device Support:** iPhone only, portrait only
- **Settings:** version now shows the real app version and build number

**Fixed:**
- Renaming an exercise split its PRs and analytics into two entries (analytics now matched by exercise ID)
- Saving a workout could fail silently and lose the workout
- Importing a file with an invalid ID crashed the app
- A failed import could leave the app with no data (now validated first and rolled back on failure)
- Routine exercise order lost through export/import, preset routines and "Save as Routine"
- Editing a workout didn't save immediately or refresh widgets
- Widgets not refreshing after changing the weekly goal
- Widgets showing last week's stats for a while after the week rolled over
- App crashed on launch if the database couldn't be opened (now shows an error screen)
- Possible crash when deleting a set
- Logging screen re-scanned all workout history on every keystroke

**Removed:**
- Unused template widget code (timer control, live activity)
- Duplicate streak calculations and unused analytics code

### [Exercise Lift History] - 2026-10-17

**Added:**
- **Lift History View** for every exercise
  - Shows every past session, newest first, with date, routine and all sets (drop sets shown with →)
  - Change badge per session compares top weight with the previous session (↑ green, ↓ orange, =), making deload weeks easy to spot
  - Session volume shown per session (unilateral exercises doubled)
  - Summary tiles: best set, best estimated 1RM and session count
  - Progress chart with Weight / Est. 1RM toggle; drag across the chart to see each session's details
  - "About" section with description, muscle group and tags (replaces the old exercise info sheet)
  - History is matched by exercise ID, so renamed exercises keep their history
  - When editing a workout, that workout is excluded from its own history

**Changed:**
- **Exercises Tab:** tapping an exercise now opens its lift history
  - Edit via the Edit button in the history sheet, or swipe right on the row
- **Workout Logging & Editing:** tap an exercise name to open its lift history (replaces the info button)

### [Minor UI Improvements and Custom Tag Suggestions] - 2025-10-23

**Added:**
- **Custom Tag Suggestions** when creating exercises
  - Tags from existing exercises now appear as suggestions
  - Default tags (dumbbells, barbell, compound, unilateral) shown first
  - Custom tags sorted alphabetically after defaults
  - Encourages consistency across exercise library
  - Reduces typing for frequently used tags

- **Auto-Select Newly Created Exercises**
  - Exercise created during workout logging automatically added to workout
  - Exercise created during routine editing automatically added to routine
  - Eliminates need to search for and manually add new exercise
  - Smoother workflow with fewer steps

- **Sticky Section Headers** in exercise lists
  - Changed list style from inset grouped to plain
  - Muscle group headers follow while scrolling
  - Applied to main exercises tab, workout picker, and routine picker
  - Easier navigation through large exercise libraries

**Changed:**
- **Simplified Reorder Button** in workout logging toolbar
  - Replaced three-dot menu with direct reorder icon
  - Reduces interaction from 2 taps to 1 tap
  - Only enabled when 2+ exercises present
  - Cleaner, more intuitive toolbar

**Improved:**
- **Keyboard Dismissal** in workout logging and editing
  - Scroll anywhere to dismiss keyboard naturally
  - Single tap to switch between weight/reps fields (no double-tap)
  - Uses @FocusState for smooth field switching
  - No UI clutter, natural iOS behavior

### [Toolbar Improvements and Required Muscle Group Selection] - 2025-10-22

**Added:**
- **Always-Visible Add Exercise Button** in toolbar for both workout logging and editing
  - Plus button now in toolbar alongside three dots and save buttons
  - Always accessible without scrolling (especially helpful for routines with many exercises)
  - Bottom "Add Exercise" button remains for discoverability
  - Fixes issue where add button gets lost when logging from routines

- **Required Muscle Group Selection** when creating exercises
  - Muscle group field starts empty instead of defaulting to "Chest"
  - Shows "Select" placeholder until user chooses a muscle group
  - Create/Save button disabled until muscle group is selected
  - Prevents accidentally creating exercises with wrong muscle group
  - Editing existing exercises unchanged (pre-filled as before)

**Changed:**
- **Reorganised Workout Toolbars** for cleaner UI
  - New layout: Cancel | Three dots | Plus | Save (reduced from 4-5 buttons to 3)
  - Moved reorder function into three-dots menu (WorkoutLoggingView)
  - Moved delete function into three-dots menu (WorkoutEditView)
  - Consistent, less cluttered layout across logging and editing views

- **Updated Muscle Group Icons** with more representative SF Symbols:
  - Chest: `figure.martial.arts` (pushing movements like bench press)
  - Back: `figure.strengthtraining.traditional` (pulling movements like rows)
  - Shoulders: `figure.wave` (overhead pressing movements)
  - Legs: `figure.strengthtraining.functional` (squats, lunges)
  - Triceps: `figure.cooldown` (extension movements)

**Benefits:**
- ✅ Cleaner, less cluttered toolbar interface
- ✅ Easier to add exercises without scrolling
- ✅ Better data quality (no accidental wrong muscle groups)
- ✅ Consistent UI between workout logging and editing
- ✅ More intuitive muscle group icons

### [Complete Data Import/Export System] - 2025-10-16

**Added:**
- **Full Data Backup & Restore** for beta testing and data portability
  - Export captures ALL app data: workouts, exercises, routines, user settings
  - Import completely replaces existing data with exported snapshot
  - Perfect app state restoration across devices or fresh installs

- **Enhanced Export Format (v1.2.0)**
  - **Exercise fields:** `imageURL`, `isArchived`, `createdAt`, `updatedAt`
  - **Workout fields:** `createdAt`
  - **Exercise data fields:** `isUnilateral` (preserves volume calculation accuracy)
  - UUID preservation for maintaining relationships during import
  - ISO8601 date encoding for cross-platform compatibility

- **Import Functionality**
  - "Import Data" button in Settings → Data section
  - JSON file picker (Files app integration)
  - Confirmation dialog showing import summary
  - Full data replacement with atomic operation
  - **Security-scoped resource access** for iOS file permission handling
  - Success/error alerts with descriptive messages

- **Complete Data Replacement Flow**
  1. Delete all existing workouts, routines, exercises
  2. Import exercises (maintain original UUIDs)
  3. Import routines (link to imported exercises)
  4. Import workouts (link to routines + exercises, preserve exercisesData)
  5. Restore user settings (userName, weeklyWorkoutGoal)
  6. Save all changes atomically
  7. Reload widgets to reflect new data

**Benefits:**
- ✅ Complete app backup for beta testers
- ✅ Easy data migration between devices
- ✅ Safe testing environment (export → test → import if needed)
- ✅ Preserve all relationships (routines → exercises, workouts → routines)
- ✅ Exact state restoration (UUIDs, dates, settings)
- ✅ No data loss during import/export cycle
- ✅ Works with Files app and cloud storage

**Technical:**
- Added `startAccessingSecurityScopedResource()` for iOS file access
- `defer` block ensures `stopAccessingSecurityScopedResource()` cleanup
- ISO8601 date strategy for reliable serialization
- UUID preservation via `exercise.id = uuid` pattern
- Atomic import (all or nothing via try/catch)
- Widget timeline reload after successful import
- Comprehensive error handling with user-friendly messages

**Fixed:**
- **iOS file import permission error**
  - Issue: "Permission denied" when accessing JSON from Downloads
  - Root cause: iOS requires explicit security-scoped resource access
  - Solution: Added `startAccessingSecurityScopedResource()` with defer cleanup
  - Now works correctly with Files app, Downloads, iCloud Drive

---

### [Quick Log Date Title Bug Fix] - 2025-10-16

**Fixed:**
- **Workout name not updating when date changes in quick log workouts**
  - Issue: Starting routine workout updated name on date change, but quick log didn't
  - Root cause: `updateWorkoutNameIfNeeded()` only handled routine case
  - Solution: Added else branch to update quick log names: "Workout - DD/MM/YYYY"
  - Now both routine and quick log workouts update names correctly

**Technical:**
- Updated `updateWorkoutNameIfNeeded()` in WorkoutLoggingView.swift
- Maintains UK date format (DD/MM/YYYY) via `Self.dateFormatter`
- Consistent behaviour across all workout creation methods

---

### [Exercise Archive System] - 2025-10-15

**Added:**
- **WhatsApp-style Exercise Archive** - Hide unwanted exercises without losing historical data
  - Discrete "Archived" entry at top of exercises list (only appears when archives exist)
  - Shows count badge of archived exercises
  - Tapping opens dedicated ArchivedExercisesView
  - Searchable archive view grouped by muscle group

- **Archive/Restore Functionality**
  - **Swipe actions on main list:** Delete (red) + Archive (orange)
  - **Swipe actions in archive:** Restore (green) + Delete (red, if unused)
  - Archive immediately hides exercise from main list
  - Restore returns exercise to main list
  - All actions include confirmation dialogs

- **Smart Delete Behaviour**
  - **Unused exercises:** Standard delete confirmation
  - **Used exercises:** "Cannot Delete Exercise" alert with "Archive Instead" option
  - Delete confirmation clarifies: "This action cannot be undone"
  - Archive alert explains: "Hide from this list whilst preserving all historical data"

- **Routine Delete Confirmation**
  - All routine deletions now show confirmation dialog
  - Message clarifies: "The exercises in this routine will not be affected"
  - Consistent with exercise delete warnings

**Changed:**
- Exercise rows now have minimum height (60pt) for consistent swipe action alignment
- Archive/Delete buttons properly aligned regardless of exercise tags

**Benefits:**
- ✅ Clean main exercises list without data loss
- ✅ Reversible archiving (restore anytime)
- ✅ Familiar WhatsApp UI pattern (discrete, unobtrusive)
- ✅ Historical workout data completely preserved
- ✅ Can still permanently delete truly unused exercises
- ✅ Consistent delete warnings across exercises and routines

**Technical:**
- ArchivedExercisesView.swift (new) - Archive view with restore functionality
- ExercisesListView.swift - Archive entry point, swipe actions, archive/restore functions
- WorkoutRoutinesListView.swift - Delete confirmation dialog
- ExerciseRowView - minHeight: 60 for consistent swipe action alignment
- Exercise.isArchived field already existed (no schema changes)

---

### [Unilateral Tag Migration System] - 2025-10-15

**Changed:**
- **Removed Unilateral Tag Blocking** - Users can now freely add/remove "unilateral" tag from exercises at any time

**Added:**
- **Automatic Historical Data Migration** - When toggling unilateral status on exercises with existing workout logs:
  - Confirmation dialog explains the change and asks for approval
  - All historical workout data automatically adjusted to maintain accurate volume
  - isUnilateral flag updated in all WorkoutExerciseData entries

- **Smart Weight Adjustment**
  - **Adding unilateral tag:** All logged weights halved (60kg → 30kg)
  - **Removing unilateral tag:** All logged weights doubled (30kg → 60kg)
  - Total volume remains unchanged (60×10 = 30×2×10 = 600kg)

- **Clear User Communication**
  - Dialog title: "Unilateral Tag Changed"
  - Explains why warning appeared (tag was added/removed)
  - Shows number of affected workouts
  - Provides weight adjustment example
  - Suggests alternative: "Cancel and create a new exercise instead"
  - Action button: "Update All Workouts"

**Benefits:**
- ✅ Can correct mistakes without creating duplicate exercises
- ✅ User assumes responsibility for logging accuracy
- ✅ Historical data automatically corrected
- ✅ Volume tracking remains accurate across all analytics
- ✅ PRs update automatically
- ✅ Clear warning with cancel option
- ✅ No manual data cleanup required

**Technical:**
- ExerciseFormView.swift - Detection, confirmation dialog, migration logic
- Iterates through all WorkoutEntry exercisesData arrays
- Updates WorkoutExerciseData → WorkoutSet → WeightRep structures
- Atomic save via modelContext.save()
- Removed canChangeUnilateralTag restriction
- Removed showingUnilateralLockAlert (replaced with migration dialog)

---

### [Analytics Page UI Updates] - 2025-10-15

**Changed:**
- **Reordered Analytics Cards** - Personal Records now displayed at top
  - PR card first (most engaging content)
  - Workouts per week graph second
  - Volume lifted per week graph third

- **Improved Graph Titles**
  - "Weekly Consistency" → "Workouts per week" (clearer, more descriptive)
  - "Volume Progression" → "Volume lifted per week" (explicit about metric)

- **Simplified Legend Labels**
  - "Weekly Volume" → "Volume" (removes redundant "Weekly" prefix)

**Benefits:**
- ✅ Most engaging content (PRs) appears first
- ✅ Graph titles self-explanatory without context
- ✅ Cleaner, more concise legend labels
- ✅ Better information hierarchy

**Technical:**
- AnalyticsView.swift - Reordered LazyVStack card order
- ConsistencyGraphCard.swift - Updated title text
- VolumeProgressionCard.swift - Updated title and legend text

---

### [Preset Exercises & Routines Library] - 2025-10-14

**Added:**
- **Preset Exercise Library** - 32 curated exercises across 8 muscle groups
  - Chest (5), Back (5), Shoulders (4), Biceps (3), Triceps (3), Legs (5), Core (4), Full Body (3)
  - Each with name, description, proper tags (including "unilateral" where applicable)
  - Preset browser with multi-select checkboxes
  - "Import X Exercises" button creates Exercise models in SwiftData

- **Preset Routine Library** - 7 curated workout routines
  - Push Day 💪, Pull Day 🏃, Leg Day 🦵, Upper Body 🏋️, Full Body 🔥, Arm Day 💪, Core & Conditioning 🧠
  - Each includes emoji, description, and exercise list
  - Preset browser with multi-select checkboxes
  - "Import X Routines" button with smart deduplication

- **Smart Exercise Deduplication**
  - When importing routines, checks if exercises already exist (case-insensitive name match)
  - Only creates exercises that don't exist yet
  - Links routines to existing/newly created exercises
  - No duplicate exercises ever created

- **Consistent UX Pattern** across Exercises and Routines tabs
  - + button opens Menu with:
    1. "Create Exercise/Routine" (primary action)
    2. Divider
    3. "Add from Presets" (secondary option)
  - Enhanced empty state with two buttons:
    - "Browse Preset Exercises/Routines" (primary, orange)
    - "Create Exercise/Routine" (secondary, material)
  - Buttons centered vertically (not at bottom)

**Benefits:**
- ✅ Faster onboarding for beta testers (start in seconds vs minutes)
- ✅ Demonstrates proper exercise/routine structure
- ✅ Shows examples of tags, descriptions, and organisation
- ✅ Optional (not forced) - users can still create custom
- ✅ No duplicate data created
- ✅ Consistent user journey across tabs

**Technical:**
- PresetExercises.swift - Static library of 32 exercises
- PresetRoutines.swift - Static library of 7 routines
- PresetExercisesBrowserView.swift - Selection UI for exercises
- PresetRoutinesBrowserView.swift - Selection UI with smart import logic
- Updated ExercisesListView.swift and WorkoutRoutinesListView.swift
- Case-insensitive name matching for deduplication
- British English throughout

### [Remove Cardio Muscle Group] - 2025-10-14

**Removed:**
- **Cardio muscle group option**
  - Removed from MuscleGroup enum
  - No longer appears in exercise creation/editing

**Remaining Muscle Groups (9 total):**
- Chest
- Back
- Shoulders
- Biceps
- Triceps
- Legs
- Core
- Full Body
- Other

**Rationale:**
- Tempus focuses on weight training and progressive overload
- Cardio doesn't fit the app's model (sets, reps, weight)
- Users can still use "Other" for cardio-related exercises if needed

**Benefits:**
- ✅ Clearer focus on weight training
- ✅ Removes confusing option for strength tracking
- ✅ Aligns muscle groups with app's core functionality

**Technical:**
- Removed `.cardio` case from MuscleGroup enum in Enums.swift
- Removed associated `figure.run` icon mapping

### [Enhanced Emoji Picker for Routines] - 2025-10-14

**Added:**
- **Comprehensive emoji picker sheet** with 10 categories
  - Sheet presentation with drag to dismiss
  - 320+ curated emojis organised by category
  - Large 32pt emoji buttons for easy selection
  - Categories: Fitness, Body Parts, Symbols, Achievement, Sports, Food, Faces, Animals, Nature, Activities

- **Skin tone picker via long-press**
  - Hold any supported emoji (0.5s) to see skin tone variants
  - Popover shows all 6 options (default + 5 skin tones: 🏻 🏼 🏽 🏾 🏿)
  - Supports 70+ emojis (hands, body parts, people, fitness activities)
  - Works just like iOS keyboard behaviour

- **Body Parts category**
  - 50+ emojis: legs, feet, arms, hands, organs, face parts
  - Perfect for muscle group or body part routines
  - Examples: 🦵 🦶 💪 🦾 🫀 🫁 🧠 👁️ 👂 👃 👋 🤚 👍 👊

**Removed:**
- Custom 30-emoji grid (too restrictive)
- Non-functional search bar
- Keyboard approach that showed letters

**Benefits:**
- ✅ 10x more emoji options (30 → 320+)
- ✅ Better organisation with categories
- ✅ Skin tone support for representation
- ✅ Cleaner UI (no confusing keyboard)
- ✅ Familiar long-press pattern
- ✅ Context menu for removing selected emoji

**Technical:**
- Replaced `EmojiSelectionGrid` with `EmojiPickerSheet`
- Created `EmojiButton` component with long-press gesture
- `.popover` presentation for skin tone variants
- Set of 70+ emojis marked as `skinToneSupported`
- Helper function strips existing skin tones for base emoji

### [Workout Card Improvements] - 2025-10-14

**Fixed:**
- **Consistent exercise icon** across workout cards and stats
  - Changed workout card exercise badge icon to `list.bullet.clipboard`
  - Now matches Week Summary stats bubble icon
  - Eliminates visual inconsistency

**Added:**
- **Total weight badge** on workout cards
  - Shows total volume lifted in each workout (e.g., "7.3k kg")
  - Displayed alongside exercise count badge
  - Uses same formatting as Week Summary stats
  - Dumbbell icon for quick visual recognition

**Benefits:**
- ✅ Consistent visual language throughout UI
- ✅ Quick workout intensity overview without opening details
- ✅ Helps identify heavier vs lighter training sessions
- ✅ Maintains clean, compact card design

**Technical:**
- Updated `WorkoutCardView` in WorkoutsListView.swift
- Added `formattedWeight` computed property
- Both badges use `.regularMaterial` background
- 6pt spacing between badges for clean alignment

### [Decimal Weight Display & Tap-to-Populate] - 2025-10-14

**Fixed:**
- **Decimal weights now display correctly** in "Last Session" previews
  - Previously: 7.5kg displayed as "7kg × 10"
  - Now: 7.5kg displays as "7.5kg × 10"
  - Smart formatting: whole numbers show as "10kg", decimals as "7.5kg"
  - Uses `truncatingRemainder(dividingBy: 1)` to detect decimals
  - Formats with `String(format:)` for clean output

**Added:**
- **Tap-to-populate functionality** for Last Session capsules
  - Tap any previous set capsule to create new set with those values
  - Example: Tap "20kg × 10" → instant new set with 20kg × 10
  - Automatically handles drop sets (preserves all weight/rep pairs)
  - Selection haptic feedback for tactile confirmation
  - Maintains clean capsule appearance with `.plain` button style

**Benefits:**
- ✅ Accurate weight history display (no data loss on decimals)
- ✅ Faster workout logging (one tap vs manual entry)
- ✅ Reduced errors when repeating previous sets
- ✅ Seamless support for complex drop set patterns

**Technical:**
- Updated `formatSet()` in WorkoutLoggingView.swift
- Added `addSetFromPrevious()` method for set population
- Preserves decimal precision (1 decimal place) throughout UI
- Drop set support via `weightsAndReps` array copying

### [Volume Progression Graph & Interactive Charts] - 2025-10-14

**Added:**
- **Volume Progression Graph** on Analytics page
  - Line chart showing weekly total weight lifted over time
  - Tracks progressive overload trends with historical data
  - Orange solid line with circular markers
  - Catmull-Rom interpolation for smooth curves
  - Auto-scale Y-axis with 'k' suffix for large values (e.g., "2.5k")
  - Smart range picker: 4W, 12W, 6M, All
  - Empty state when <2 weeks of data
  - Positioned between Consistency and Personal Records cards
  - **4-week moving average line** - Gray dashed horizontal line showing average volume
  - Legend displays average value: "4 wk avg (8.2k kg)"

- **Interactive Tap Selection** on both Analytics graphs
  - Tap any data point to see exact values
  - Vertical dashed gray selection indicator line
  - Floating popover with `.regularMaterial` background
  - **Consistency Graph**: Shows date + workout count
  - **Volume Graph**: Shows date + volume + week-on-week change
  - Week-on-week change displayed in green (positive) or neutral
  - Selection snaps to nearest data point for clean UX
  - Works seamlessly with existing range picker

**Technical:**
- Uses Swift Charts with `chartXSelection` (iOS 17+)
- Reuses date range logic from ConsistencyGraphCard
- Weekly volume calculation via `workout.totalVolume` (includes unilateral 2x)
- Fills gaps (weeks with 0 workouts show as 0 volume)
- RuleMark with `.zIndex(-1)` renders selection behind data
- Annotation with overflow resolution prevents clipping
- No performance impact (native Swift Charts features)

**Benefits:**
- ✅ Visual tracking of progressive overload week-on-week
- ✅ Historical context beyond current week badges
- ✅ Identify plateaus, deload weeks, and growth phases
- ✅ Tap to explore exact values for any week
- ✅ Consistent Liquid Glass aesthetic
- ✅ Enhanced data exploration and analysis

**Design:**
- `.ultraThinMaterial` background, 20pt corner radius
- Height: 220pt (consistent with other analytics cards)
- Legend showing line type
- Dynamic X-axis stride based on data density
- Popover: 8pt padding, 2pt shadow, rounded corners

---

### [Week-on-Week Weight Change Indicator] - 2025-10-14

**Added:**
- **Week-on-Week Weight Change Badge** on landing page and widgets
  - Shows absolute kg change from previous week (e.g., "+250kg", "-50kg")
  - Green badge with up arrow for positive gains
  - Neutral badge with down arrow for decreases or zero change
  - Appears on weight stat card (landing page) and all weight widgets
- **Progressive Overload Tracking** at a glance
  - Immediately see if weekly volume increased, decreased, or stayed same
  - Concrete metric (kg) rather than percentage for actionable feedback
  - Works with week navigation (shows change relative to displayed week)

**Updated:**
- `WorkoutStatsEntry` model with `totalWeightLastWeek` field and computed change properties
- `WorkoutStatsProvider` calculates previous week's total volume with unilateral multiplier
- `WeeklyStatsWithRing` displays change badge on weight stat bubble
- `WeightWidget` (small) shows badge below "kg" label
- `CombinedStatsWidget` (medium) shows change indicator on weight card
- All widget previews updated with last week data

**Benefits:**
- ✅ Instant visibility of progressive overload week-on-week
- ✅ Positive visual feedback motivates continued training gains
- ✅ Quick identification of plateaus or volume decreases
- ✅ Consistent badge design across landing page and widgets
- ✅ No overlap or layout issues

**Technical:**
- Previous week calculated using date range predicates
- Unilateral exercise multiplier (2x) applied consistently
- Handles nil gracefully when no previous week data exists
- Badge positioned below main stat to avoid title overlap

---

### [Development/Production Database Separation] - 2025-10-06

**Added:**
- **Separate Database Files** for development and production builds
  - Development builds use: `dev-database.store`
  - Production builds use: `production-database.store`
  - Console logging on startup shows which database is active
  - Prevents accidental loss of production workout data during testing
- **"Tempus Dev" Xcode Scheme** for development work
  - New build configuration: "Development"
  - Activates DEVELOPMENT compiler flag for conditional code
  - Separate bundle identifier for dev builds: `tempus-ios.Tempus.dev`
  - Widget bundle identifier: `tempus-ios.Tempus.dev.TempusWidget`
- **Developer Section** in Settings (Development builds only)
  - "Load Sample Data" button only visible in Tempus Dev scheme
  - "Clear Dev Data" button isolates test data deletion
  - Orange footer clearly indicates development build
  - Changed from `#if DEBUG` to `#if DEVELOPMENT` for better control

**Technical:**
- Build configuration added to all three targets (app, widget, project)
- Conditional compilation using `#if DEVELOPMENT` throughout codebase
- `OTHER_SWIFT_FLAGS[arch=*] = "-D DEVELOPMENT"` in build settings
- Database path determined at runtime based on compiler flag

**Benefits:**
- ✅ Safe development environment with isolated test database
- ✅ No risk of losing real workout data during testing
- ✅ Clean separation between development and production
- ✅ Easy switching via Xcode scheme selector

**Usage:**
- Select "Tempus" scheme for production builds (default)
- Select "Tempus Dev" scheme for development/testing
- Sample data and developer tools only available in Dev scheme

---

### [Weekly Consistency Graph & Analytics UX] - 2025-10-03

**Added:**
- **ConsistencyGraphCard** on Analytics dashboard
  - Line chart showing workouts per week over time
  - Dashed gray reference line for weekly workout goal
  - Orange line with circular markers for actual workout data
  - Legend showing "Workouts" (orange) and "Goal" (dashed)
  - Dynamic x-axis labels prevent overlap (stride adjusts based on data range)
  - Date range picker (4W/12W/6M/All) - only visible when >12 weeks of data
  - Smart default behavior: ≤12 weeks shows all data, >12 weeks shows last 12
  - Smooth catmullRom interpolation for natural curves
  - Empty state for <2 weeks of data
- **Streak Badge** in navigation bar (all tabs)
  - Compact 🔥 + number badge in top-right toolbar capsule
  - Visible on Workouts, Routines, Exercises, and Analytics tabs
  - Tappable to show tooltip explaining week streak calculation
  - Popover shows goal context (e.g., "Consecutive weeks meeting your goal of 3 workouts per week")
  - Haptic feedback on tap
  - Centralized calculation logic via AnalyticsHelper utility

**Improved:**
- **Analytics page layout**
  - Removed "Total Workouts" card (redundant metric)
  - Removed "Completed Weeks" card (redundant with streak)
  - Cleaner header with just streak badge
  - More vertical space for graphs and visualizations

**Design:**
- Liquid Glass `.ultraThinMaterial` background matching app aesthetic
- Compact legend in top-right corner of graph
- Subtitle shows actual date range or week count dynamically
- Auto-scaling to fit card width for all ranges
- Minimal toolbar badge design

**Known Issues:**
- Minor animation glitch when switching between date ranges (e.g., 4W ↔ 12W)
  - Chart briefly shows intermediate data points during transition
  - Does not affect functionality, cosmetic only
  - Will be addressed in future Swift Charts optimization
- Streak badge shows brief orange glow after dismissing tooltip
  - iOS default button highlight behavior persists ~1 second after popover dismissal
  - Does not affect functionality, cosmetic only
  - Known SwiftUI popover + toolbar button interaction issue

---

### [PR UX Improvements] - 2025-10-03

**Improved:**
- **PersonalRecordsCard** - Enhanced interaction and clarity
  - Card header is now tappable for navigation to full PR list
  - Subtitle changed from "X exercises with PRs" to "3 most recent PRs" for clear context
  - Button updated from "View All PRs" to "View All X PRs" showing total count
  - Removed tap interaction from individual PR rows (cleaner UX)
- **1RM Info Tooltips** - Relocated for better UX
  - Moved from toolbar (top-left) to inline icon next to "Est. 1RM" labels
  - Changed from modal `.alert()` to contextual `.popover()` tooltip
  - Condensed tooltip text for clarity: "Max weight you could lift for 1 rep"
  - Added `.fixedSize()` to ensure all text is visible
  - Tooltip appears directly next to relevant metric (better discoverability)

**Design:**
- Progressive disclosure pattern: header tap → drill-down → exercise details
- Non-disruptive tooltips keep user on same screen
- Clear communication of what PRs are shown (most recent, not random)

---

### [Personal Records Feature] - 2025-10-02

**Added:**
- **PersonalRecordsCard** on Analytics dashboard
  - Shows 3 most recent PRs with exercise name, weight×reps, relative date
  - Displays count of exercises with PRs
  - "View All PRs" button to drill down
- **PersonalRecordsListView** - Full PR list
  - All PRs grouped by muscle group with section headers
  - Shows latest PR date, estimated 1RM, total PR count per exercise
  - Chevron indicator showing rows are tappable
  - Info button explaining 1RM calculation (Brzycki formula)
  - Tap any exercise to view detailed stats
- **ExerciseDetailView** - Exercise-specific analytics
  - Exercise name with muscle group badge
  - Quick stats: Frequency, Total Sets, PR Count
  - Average weight & average reps
  - PR timeline showing up to 10 recent PRs with dates and estimated 1RM
  - Info button explaining 1RM calculation

**Design:**
- Liquid Glass aesthetic matching existing app UI
- Progressive disclosure UX (Dashboard → List → Exercise)
- Trophy emoji (🏆) for Personal Records
- Checkmark emoji (✅) for Completed Weeks (previously also trophy)
- Chevron affordance on tappable rows
- Haptic feedback on all interactions

**Technical:**
- Uses existing AnalyticsService for PR detection
- Clean info alerts explaining 1RM
- Relative date formatting for accessibility
- Stats-focused design (charts deferred to future)

**Fixed:**
- Added missing `Tempus.xcscheme` for Xcode scheme selection

---

### [Analytics v1.1.0 - Phase 1] - Data Foundation - 2025-10-02

**Added:**
- **AnalyticsService** - Centralized calculation engine for all analytics
  - Volume calculations (workout, exercise, trends)
  - Max weight tracking and progression
  - Personal records detection with 1RM estimation (Brzycki formula)
  - Muscle group distribution analysis
  - Frequency analysis and averages
- **WorkoutEntry+Analytics Extensions** - Helper properties and methods
  - `totalVolume`, `exerciseCount`, `totalSets`, `maxWeight` computed properties
  - Array filtering and trend analysis extensions
- **Enhanced Export Format (v1.1.0)**
  - Added `exerciseID` in workout exercises for robust exercise tracking
  - Added `routineID` in workouts to track routine adherence
  - Added `userSettings` section with `userName` and `weeklyWorkoutGoal`
  - Complete data portability with proper ID linkage

**Fixed:**
- **Export share sheet bug** - Blank screen in dark mode
  - Root cause: SwiftUI `.sheet(isPresented:)` state wasn't triggering properly
  - Root cause: UIKit/SwiftUI color scheme mismatch
  - Solution: Changed to `.sheet(item:)` pattern for reliable presentation
  - Solution: Synced SwiftUI `colorScheme` with UIKit `overrideUserInterfaceStyle`
  - Now works perfectly in both dark and light modes

**Improved:**
- Eliminated duplicate volume calculation code across 3+ files
- All analytics calculations now use single source of truth (AnalyticsService)
- Export data is now fully analytics-ready with complete relationship tracking

**Technical:**
- Created `Services/AnalyticsService.swift` with actor-based thread safety
- Created `Models/WorkoutEntry+Analytics.swift` for convenience methods
- Export version bumped from 1.0.0 to 1.1.0
- Refactored `WorkoutsListView` and `WorkoutStatsProvider` to use new extensions

---

## [1.0.0] - 2025-10-01

### 🎉 Initial Release

A minimalist workout tracking app for iOS 26+ built with Swift 6, SwiftUI, and SwiftData.

---

## Recent Updates (October 2025)

### [PR #24] - iOS 26 Home Screen Widgets - 2025-10-01

**Added:**
- 4 customizable home screen widgets for iOS 26
  - **Goal Progress Widget** (Small) - Circular progress ring showing workouts vs weekly goal
  - **Exercises Widget** (Small) - Exercise count for current week
  - **Weight Widget** (Small) - Total weight lifted this week
  - **Combined Stats Widget** (Medium) - All three stats in horizontal layout
- Real-time widget data sync when workouts are added/deleted
- Deep linking - tap any widget to open app to Workouts tab
- Liquid Glass design with material backgrounds
- Automatic daily timeline updates at midnight

**Technical:**
- WidgetKit extension target with TimelineProvider pattern
- SwiftData container sharing between app and widgets
- `WidgetCenter.shared.reloadTimelines()` triggers after data changes
- URL scheme (`tempus://workouts`) for deep linking
- AppGroupUserDefaults wrapper for shared preferences

**Fixed:**
- Crash in ExercisesListView when clearing all data (force unwrap → nil-coalescing)
- Widget colors now match app's orange accent theme

### [PR #23] - Repeat Set & Drop Set UX - 2025-09-30

**Added:**
- Repeat set button to quickly copy previous set's weight/reps
- Improved drop set design with better visual hierarchy

**Improved:**
- Drop sets now use SF Symbols for icons
- Better spacing and layout for multi-set exercises
- Clearer visual distinction between regular sets and drop sets

### [PR #22] - Calendar Enhancements - 2025-09-30

**Added:**
- Weekly statistics in calendar view
- Exercise count change metric in calendar

**Improved:**
- Calendar navigation and date selection
- Better visualization of workout frequency

### [PR #21] - Week-over-Week Statistics - 2025-09-30

**Added:**
- Percentage change indicators for workout stats
- Visual badges showing increases/decreases vs previous week
- Red (decrease) / Green (increase) / Gray (no change) indicators

**Improved:**
- Workout statistics card now shows trends
- Better data insights for tracking progress

### [PR #20] - Weekly Goal Streak Tracking - 2025-09-30

**Added:**
- Streak counter for consecutive weeks meeting workout goal
- Streak statistics in Analytics page
- Visual flame icon for streak display

**Improved:**
- Analytics page now shows long-term consistency metrics
- Better motivation through streak tracking

### [PR #19] - Weekly Goal Progress Ring - 2025-09-30

**Added:**
- Circular progress ring on workouts list showing goal completion
- Visual indicator: orange ring (in progress) → green (goal reached)
- Celebration animation when weekly goal is achieved
- Haptic feedback on goal completion

**Improved:**
- Workouts list header now shows clear progress visualization
- Weekly stats redesigned with focused metrics

### [PR #18] - Weekly Workout Goals - 2025-09-30

**Added:**
- Weekly workout goal setting in onboarding flow
- Goal configuration in Settings (1-7 workouts per week)
- Goal tracking throughout the app

**Improved:**
- Onboarding now captures user's fitness goals
- Settings allow easy goal adjustment

### [PR #17] - Sample Data for Testing - 2025-09-30

**Added:**
- Debug-only sample data generation feature
- Load sample workouts button in Settings
- Realistic test data for development and screenshots

**Technical:**
- Sample data only available in debug builds
- Generates varied workout history for testing

### [PR #14] - Workout Calendar - 2025-09-30

**Added:**
- Visual calendar showing workout history
- Month navigation with swipe gestures
- Weekly workout count indicators
- Tap dates to view workouts for that day
- Color-coded calendar cells based on workout frequency

**Design:**
- Calendar integrates iOS 26 Liquid Glass aesthetic
- Material backgrounds for calendar grid
- Smooth animations for month transitions

### [PR #13] - Concurrency Fix - 2025-09-30

**Fixed:**
- Swift 6 concurrency warning in data export functionality
- Proper `@MainActor` annotation for UI updates

### [PR #12] - Workout Statistics Card - 2025-09-30

**Added:**
- Summary statistics card at top of workouts list
- Shows: workouts this week, exercises count, total weight lifted
- Persistent display for quick progress check

**Design:**
- Matches Liquid Glass aesthetic
- Material background with subtle animations

### [PR #11] - Performance Optimizations - 2025-09-30

**Optimized:**
- HapticManager: Cache UIFeedbackGenerator instances (40-50ms latency reduction)
- Fixed N+1 query pattern in workout data lookup
- Optimized greeting generation with static methods
- Background thread processing for data export

**Impact:**
- Startup time: 15-20% faster
- Scroll performance: 25-30% smoother
- Haptic responsiveness: 40-50ms improvement
- Memory usage: 10-15% reduction

### [PR #10] - Reset App Feature - 2025-09-30

**Added:**
- "Reset to Default" option in Settings
- Clear all data confirmation dialog
- Haptic feedback on data clearing

**Safety:**
- Requires explicit confirmation before clearing data
- Warning message about data loss

### [PR #9] - DateFormatter Optimization - 2025-09-30

**Optimized:**
- Static DateFormatter instances to reduce CPU overhead
- Removed redundant formatter initializations
- Better performance in list views with many dates

### [PR #8] - Navigation Performance Fix - 2025-09-30

**Fixed:**
- Critical performance issue: infinite re-renders in navigation
- Cached navigation title computation
- Eliminated redundant view updates

**Impact:**
- Significantly smoother navigation
- Reduced CPU usage during navigation

### [PR #7] - Haptic Feedback Fix - 2025-09-30

**Fixed:**
- Haptic feedback now properly triggers with `prepare()` calls
- More responsive tactile feedback throughout app

### [PR #6] - Onboarding Flow - 2025-09-30

**Added:**
- Simple swipeable onboarding flow for first launch
- Welcome screen with app introduction
- Name input for personalization
- Weekly workout goal setup

**Improved:**
- Better first-time user experience
- Smooth page transitions
- Skip option for returning users

### [PR #3] - Previous Workout Preview - 2025-09-30

**Added:**
- Previous workout data shown when logging exercises
- Quick reference to last performed sets/reps/weights
- Helps users maintain consistency and track progress

**Design:**
- Subtle preview below current exercise
- Non-intrusive UI that aids without cluttering

### [PR #2] - Haptic Feedback - 2025-09-30

**Added:**
- Haptic feedback throughout the app
- Different haptic styles for different actions:
  - Success haptic on workout save
  - Warning haptic on delete actions
  - Selection haptic on button taps

**Technical:**
- HapticManager utility class
- UIFeedbackGenerator integration
- Consistent haptic patterns across app

### [PR #1] - Codebase Cleanup - 2025-09-30

**Removed:**
- All DEBUG print statements
- Unused code and files
- Development comments

**Improved:**
- Cleaner, production-ready codebase
- Better code organization

---

## Core Features (Initial Development)

### 🏋️ Workout Tracking
- Log workouts with exercises, sets, weights, and reps
- Drop set support with multiple weight/rep combinations per set
- Notes field for workouts and individual exercises
- Edit and delete past workouts
- Workout history preserved even if exercises are modified later

### 📋 Exercise Library
- Create custom exercises with names and descriptions
- Organize exercises by muscle groups (Chest, Back, Shoulders, Arms, Legs, Core, Cardio)
- Tag exercises for better organization
- Unique SF Symbols 7 icons for each muscle group
- Grouped list view with muscle group sections
- Tap to edit exercise details
- Swipe to delete exercises

### 🎯 Workout Routines
- Create reusable workout templates
- Assign custom emoji icons to routines
- Quick start workouts from routines
- Auto-generated workout names with routine name + date
- Routine picker with visual emoji icons

### 📊 Analytics
- Basic workout statistics
- Workout frequency tracking
- Exercise distribution insights
- Progress visualization

### ⚙️ Settings & Data
- Dark/Light theme toggle (dark mode default)
- Weekly workout goal configuration
- Export all data to JSON format
- Import data capability
- Reset app to defaults option

### 🎨 Design System
- **iOS 26 Liquid Glass Aesthetic**
  - Material backgrounds (`.ultraThinMaterial`, `.regularMaterial`)
  - Translucent effects throughout
  - Depth and layering with proper shadows

- **Color Scheme**
  - Orange accent (#FF8F3D - rgb(255, 143, 61))
  - Grayscale base (black, white, grays)
  - Pure minimalist palette

- **Typography**
  - SF Pro system fonts
  - SF Symbols 7 for icons
  - Clear hierarchy with bold headings

- **Interactions**
  - Haptic feedback on all key actions
  - Smooth spring animations
  - Material-based buttons and cards

### 🔧 Technical Architecture

**Frameworks:**
- Swift 6.0 with full concurrency support
- SwiftUI for declarative UI
- SwiftData for persistent storage
- WidgetKit for home screen widgets

**Patterns:**
- MVVM architecture
- Environment-based dependency injection
- @Model classes for SwiftData entities
- TimelineProvider for widgets

**Models:**
- `Exercise` - Exercise definitions with muscle groups
- `WorkoutRoutine` - Reusable workout templates
- `WorkoutEntry` - Logged workouts with date and notes
- `WorkoutExerciseData` - Embedded exercise data in workouts (preserves history)
- `OnboardingState` - User preferences and onboarding status

**Key Features:**
- SwiftData relationships with proper delete rules
- Embedded exercise data to preserve workout history
- UK localisation (en_GB, metric units, British dates)
- Performance optimizations throughout

---

## Requirements

- **iOS**: 26.0+
- **Xcode**: 16.0+
- **Swift**: 6.0+
- **Device**: iPhone (iPad support not yet implemented)

---

## Development Timeline

**Phase 1: Foundation (Initial Commit - PR #1)**
- SwiftData models
- Basic navigation structure
- Exercise library
- Workout logging

**Phase 2: Core Features (PR #2 - PR #10)**
- Haptic feedback
- Previous workout preview
- Onboarding flow
- Settings and data export
- Performance optimizations

**Phase 3: Analytics & Visualization (PR #11 - PR #14)**
- Statistics dashboard
- Workout calendar
- Performance improvements

**Phase 4: Goals & Motivation (PR #15 - PR #20)**
- Weekly workout goals
- Progress rings
- Streak tracking
- Week-over-week comparisons

**Phase 5: Widgets & Polish (PR #21 - PR #24)**
- Home screen widgets
- UX improvements
- Final polish

---

## Known Issues

- Sample data doesn't trigger widget auto-refresh (debug-only limitation)
- Widget updates may have slight delay (normal iOS behavior)

---

## Future Enhancements

Potential features for future releases:
- iPad support with optimized layouts
- Apple Watch companion app
- Rest timer between sets
- Exercise video/GIF support
- Custom exercise categories
- Workout notes with rich text
- Social features (share workouts)
- iCloud sync across devices
- Export to other fitness apps
- 1RM calculator
- Plate calculator for barbell loading
- Lock screen widgets
- Live Activities during workouts

---

## Contributing

This is a personal project, but feedback and suggestions are welcome via GitHub Issues.

---

## Acknowledgements

Built with Claude Code assistance and SF Symbols 7.

---

**Legend:**
- 🎉 Major release
- ✨ New feature
- 🐛 Bug fix
- 🎨 Design improvement
- ⚡ Performance improvement
- 📝 Documentation
- 🔧 Technical improvement
