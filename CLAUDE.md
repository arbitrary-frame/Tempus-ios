# Tempus - Claude Context File

This file provides essential project context for Claude Code assistance. Last updated: October 2025.

---

## ⛔️ CRITICAL REMINDERS - READ FIRST

1. **NEVER work on `master` branch** - Always create feature branch first (`git checkout -b feature/name`)
2. **ALWAYS use `iPhone 17` simulator** - iOS 26 does NOT have iPhone 15 (use iPhone 17, 17 Pro, 16e, 16, 16 Pro, iPhone Air)
3. **NEVER update CHANGELOG.md** until user approves changes before PR merge
4. **NEVER merge to master directly** - All merges via GitHub Pull Requests
5. **DO NOT be sycophantic** - Never say "You're right", "Great point", or similar validating phrases. Just acknowledge and fix the issue. We're collaborating, not seeking approval.

---

## Common Bash Commands

### Build & Run
```bash
# Clean build
xcodebuild -project Tempus.xcodeproj -scheme "Tempus Dev" clean

# Build for iPhone 17 simulator (REQUIRED - iOS 26 compatible)
xcodebuild -project Tempus.xcodeproj -scheme "Tempus Dev" -destination 'platform=iOS Simulator,name=iPhone 17' build

# Build production scheme
xcodebuild -project Tempus.xcodeproj -scheme "Tempus" -destination 'platform=iOS Simulator,name=iPhone 17' build

# List available simulators
xcrun simctl list devices | grep "iPhone"

# Boot iPhone 17 simulator
xcrun simctl boot "iPhone 17"
```

### Git Workflow
```bash
# ALWAYS check branch first (must NOT be master)
git branch

# Create feature branch (if on master)
git checkout -b feature/descriptive-name

# Commit changes
git add .
git commit -m "Your message"

# Push feature branch
git push -u origin feature/branch-name

# Create PR via GitHub CLI
gh pr create --title "Title" --body "Description"
```

### Database Migration
```bash
# Run database migration script (when needed)
./migrate-database.sh
```

---

## Core Files & Structure

### Key Data Models
- `Tempus/Models/Exercise.swift` - Exercise definitions with muscle groups, tags, isUnilateral flag
- `Tempus/Models/WorkoutEntry.swift` - Logged workouts with embedded exercise data
- `Tempus/Models/WorkoutRoutine.swift` - Reusable workout templates with emoji icons
- `Tempus/Models/Supporting/WorkoutExerciseData.swift` - Exercise performance within workouts (sets, reps, weights)

### Important Utilities
- `Tempus/Utilities/HapticManager.swift` - Cached haptic feedback (generators pre-warmed)
- `Tempus/Utilities/DesignSystem.swift` - Design tokens: surfaces (`Color.appBackground/cardBackground/insetBackground`), `Spacing`, `Radius`, `.tempusCard()`/`.tempusTile()`, `Font.metric()`, `TempusFormat` (weight/volume strings). See `DESIGN_REVIEW.md` for the redesign plan
- `Tempus/Utilities/ThemeManager.swift` - System/Light/Dark theme (`@Observable`, injected via `.environment`)
- `Tempus/Utilities/AppGroupUserDefaults.swift` - **Shared with widget target.** `AppGroup` identifiers/database URL, `UserDefaults.shared`, `Calendar.startOfWeek`
- `Tempus/Utilities/SaveErrorAlert.swift` - `.saveErrorAlert(message:)`, `ModelContext.saveOrRollback()`, `WidgetRefresher`
- `Tempus/Utilities/ExerciseTagConstants.swift` - Predefined exercise tags (`ExerciseTag.unilateral`)
- `Tempus/Services/AnalyticsService.swift` - Analytics calculations (PRs, 1RM, streaks, goals) - always keyed by exercise **ID**, never name
- `Tempus/Services/WorkoutSuggestionService.swift` - History-based suggestions: insert position, routine suggestions/skipped exercises, picker ordering. Only exercises with logged weight/reps count as "done"; thresholds are constants at the top
- `Tempus/Services/WorkoutDurationStore.swift` - How long each live-logged workout took, keyed by workout ID in UserDefaults (no schema change); shown on workout cards and included in export/import
- `Tempus/Services/RoutineArchive.swift` - Archived routine IDs in UserDefaults (`@AppStorage(RoutineArchive.key)`). Archived routines are hidden from the Routines list and every start picker (use `RoutineArchive.active(...)`), restorable from `ArchivedRoutinesView`
- `Tempus/Services/DeloadService.swift` - Deload weeks (stored as week-start dates in UserDefaults, no schema change), 6-week prompt rule, deload weight/set maths. Suggestions always use the last **non-deload** session

### Core Views
- `Tempus/Views/Workouts/WorkoutsListView.swift` - Workouts home: weeks change by swiping anywhere on the list (`WeekSwipeGesture.swift`, a UIKit pan that yields to swipe-to-delete) or ‹ ›, goal hero card, workout cards with zoom transition into `WorkoutEditView`, and a start control on This Week: empty week shows a card with recent routines, then Empty and Routine (menu of all routines) side by side; otherwise a single Start Workout menu (Empty Workout, then routines), or Resume. No + button: back-dated workouts start from the calendar (components in `WorkoutsHomeComponents.swift`; `WorkoutCardView` is shared with the calendar)
- `Tempus/Views/Workouts/WorkoutLoggingView.swift` - Workout logger (cards from `ExerciseCardSection.swift`; toolbar: Reorder, Save as Routine (a menu with Update "Routine" only when exercises differ) and Discard, no ⋯ menu; floating `LoggingBottomBar` with timer, Add Exercise and Finish, the last two floating above the keyboard while typing; Finish Workout also sits under Add Exercise in the list → `WorkoutSummaryView`; no routine prompt on Finish). `WorkoutEditView` shares the cards
- `Tempus/ContentView.swift` - 3 tabs (`AppTab`): Workouts · Progress · Library
- `Tempus/Views/LibraryView.swift` - Library tab: Routines / Exercises toggle in the nav bar, hosting `WorkoutRoutinesListView` and `ExercisesListView` (those two have no NavigationStack of their own)
- `Tempus/Views/Exercises/ExercisesListView.swift` - Exercise library (Library → Exercises)
- `Tempus/Views/Analytics/AnalyticsView.swift` - Progress tab: summary tiles, workouts-per-week bars, weekly volume, PR card and a searchable Lifts list opening `ExerciseHistoryView` (components in `ProgressComponents.swift`)
- `Tempus/Views/Settings/SettingsView.swift` - App settings (sheet from the gear on the Workouts tab); rows use `SettingsLabel` (icon on a tinted rounded square)

### Widget Files
- `TempusWidget/WorkoutStatsProvider.swift` - Shared data provider for all widgets
- `TempusWidget/WidgetComponents.swift` - Goal ring, single stat and volume change shared by the Home Screen widgets. Only rings and icons are `widgetAccentable()`, so numbers stay readable in clear/tinted Home Screens
- `TempusWidget/GoalProgressWidget.swift` - Circular progress ring widget (home screen small + Lock Screen `accessoryCircular`)
- `TempusWidget/CombinedStatsWidget.swift` - Medium widget mirroring the goal card (ring, volume, sets, exercises)
- `TempusWidget/WorkoutLiveActivity.swift` - Lock Screen / Dynamic Island Live Activity for the workout in progress (attributes in `Tempus/Utilities/WorkoutActivityAttributes.swift`, shared; driven by `WorkoutActivityController` in `ActiveWorkout.swift`)

---

## Code Style Guidelines

### Concurrency
- Project uses Swift 5 language mode with default `MainActor` isolation and approachable concurrency
- Use `@MainActor` for UI-updating code
- Use `Task.detached` for background work (e.g., JSON export)
- SwiftData queries should use proper predicates

### SwiftUI Conventions
- Use `@Observable` macro for ViewModels (not `ObservableObject`)
- Use `DesignSystem.swift` tokens for colour, surfaces, spacing and type
- Prefer `NavigationStack` over deprecated `NavigationView`
- Use `@AppStorage` for UserDefaults; for widget-visible settings use `@AppStorage(key, store: .shared)`

### Design Patterns
- **Liquid Glass:** Glass is for floating controls only (bars, buttons: `.buttonStyle(.glass)`, `safeAreaBar`). Content sits on solid surfaces via `.tempusCard()` - no materials or shadows on content cards
- **Colors:** Asset colours with light/dark/high-contrast variants: `.accent` (light #BF530A, dark #FF8F3D), `.positive` (goal met, up deltas), `.recovery` (deload), `.red` for destructive. Never use system `.orange`/`.green`/`.teal` directly. Dark-first design
- **Type:** Text styles only (no `.system(size:)` except decorative glyphs); stats use `Font.metric()`
- **Icons:** SF Symbols 7 throughout (never custom icons unless necessary)
- **Haptics:** Use `HapticManager.shared.trigger(.type)` for feedback
- **Animations:** Spring/snappy animations; check `@Environment(\.accessibilityReduceMotion)` and fall back to fades or no animation (see `WeekHeroCard`, week paging in `WorkoutsListView`). Celebrations use `keyframeAnimator` with a trigger counter, not timers

### UK Localization (IMPORTANT)
- Date format: DD/MM/YYYY (use `Locale(identifier: "en_GB")`)
- Weight: kg only (never lbs)
- Spelling: British English ("Visualisation", "Colour", "Organised")
- Numbers: Metric system only

---

## Repository Etiquette

### Branching Strategy (CRITICAL: Start Here for Every New Task)

**⛔️ BEFORE starting ANY new work, ALWAYS run these commands:**

```bash
# 1. Fetch latest from remote
git fetch origin

# 2. Switch to master (NEVER create branches from feature branches!)
git checkout master

# 3. Pull latest master
git pull origin master

# 4. NOW create your feature branch
git checkout -b feature/descriptive-name
```

**Key Rules:**
- **⛔️ NEVER commit to master** - Protected branch, all changes via PRs
- **⛔️ NEVER create feature branches from other feature branches** - Always branch from master
- **⛔️ ALWAYS verify you're on master first:** `git branch --show-current` should show "master"
- Branch naming: `feature/`, `fix/`, `refactor/`

### Pull Request Workflow (IMPORTANT: Follow These Steps)

**When you complete a task, ALWAYS create a PR immediately:**

1. **Build verification:** `xcodebuild -project Tempus.xcodeproj -scheme "Tempus Dev" -destination 'platform=iOS Simulator,name=iPhone 17' build`
2. **Create feature branch** (if not already on one): `git checkout -b feature/descriptive-name`
3. **Commit changes:** `git add . && git commit -m "message"` (include Claude Code co-authoring footer)
4. **Push branch:** `git push -u origin feature/branch-name`
5. **Create PR immediately:** `gh pr create --title "..." --body "..."`
6. **⛔️ DO NOT update CHANGELOG.md yet** - Wait for user approval first
7. **Provide PR URL to user** so they can review and test
8. **User reviews and approves** (tells you "approved", "lgtm", "looks good", etc. **in the conversation**)
9. **After approval, immediately add CHANGELOG.md to the SAME PR:**
   ```bash
   # Edit CHANGELOG.md with changes
   git add CHANGELOG.md
   git commit -m "Update CHANGELOG.md for [feature name]"
   git push
   ```
10. **User merges the single PR** (contains both feature + changelog)

**Key Points:**
- ⛔️ ALWAYS create PR when work is complete (don't wait for user to ask)
- ⛔️ NEVER update CHANGELOG.md before user approves the feature
- ✅ One PR contains everything (feature changes + changelog entry)
- ✅ Include comprehensive test plan in PR description
- ✅ Provide PR URL to user immediately after creation
- ✅ Watch for user's approval in conversation (not GitHub), then add CHANGELOG.md commit to same PR

### Commit Message Format
- `Add [feature]` - New functionality
- `Fix [issue]` - Bug fixes
- `Update [component]` - Improvements
- Include Claude Code co-authoring footer when applicable

---

## Testing Instructions

### Manual Testing (Primary Method)
- **NO UNIT TESTS** - User not comfortable with Swift testing yet
- Use `print("DEBUG: message")` liberally for debugging
- Mark temporary debug code with `// DEBUG:` comments
- Test on iPhone 17 simulator (iOS 26)

### Widget Testing
1. Build and run app on simulator
2. Long press home screen → Add widget
3. Add Tempus widgets
4. Log workout in app
5. Verify widgets update (may take a few seconds)
6. Tap widget → App opens to Workouts tab

### Key Test Cases
- Create workout with exercises
- Edit existing workout
- Create/edit workout routine
- Change weekly goal in Settings
- Export data (JSON share sheet)
- Import data (JSON file)
- Delete unused exercises (allowed)
- Try to delete used exercises (should archive instead)

---

## Project-Specific Context

### iOS 26 Specifics
- **Minimum deployment:** iOS 26.0+
- **Simulator devices:** iPhone 17, iPhone 17 Pro, iPhone 16e, iPhone 16, iPhone Air (NO iPhone 15 - doesn't exist in iOS 26)
- **Devices:** iPhone only, portrait only (iPad and landscape deliberately disabled)
- **Design language:** Liquid Glass (translucent materials, depth effects)
- **SF Symbols:** Version 7 (6,900+ icons with Draw animations)

### Data Sharing
- **App Groups:** `group.tempus.dev` (Tempus Dev scheme) and `group.tempus.prod` (Tempus scheme) - use `AppGroup.identifier`, never hard-code
- **SwiftData:** Shared store in the App Group container (`AppGroup.databaseURL`) for app + widgets
- **UserDefaults:** `UserDefaults.shared` / `@AppStorage(SharedDefaultsKey.weeklyWorkoutGoal, store: .shared)` for widget-accessible settings
- **Files compiled into the widget target:** `Exercise.swift`, `WorkoutEntry.swift`, `WorkoutRoutine.swift`, `WorkoutExerciseData.swift`, `AppGroupUserDefaults.swift`, `DesignSystem.swift`, `WorkoutActivityAttributes.swift` - shared logic (e.g. volume) belongs in these
- **Privacy manifests:** `Tempus/PrivacyInfo.xcprivacy` and `TempusWidget/PrivacyInfo.xcprivacy` - update if adding required-reason APIs

### Unilateral Exercise Logic (IMPORTANT)
- Exercises tagged with "unilateral" (e.g., dumbbell exercises, single-leg)
- User logs weight per hand/leg (e.g. 20kg dumbbells = log 20kg); volume doubles it: `WorkoutExerciseData.volume`
- **Logged weights are never modified** - toggling the tag only changes the `isUnilateral` flag (optionally on past workouts)
- `isUnilateral` field stored in `WorkoutExerciseData` (snapshot at logging time)
- Update `isUnilateral` from current Exercise tags when editing workouts

### Saving Data (IMPORTANT)
- Never use `try? modelContext.save()` in user-facing flows - use `modelContext.saveOrRollback()` and show `.saveErrorAlert`
- Don't dismiss a screen after a failed save
- To delete the object a sheet is showing: set a flag, `dismiss()`, delete in `.onDisappear` (no `asyncAfter` delays)
- Routine exercise order lives in `exerciseIDs`; use `routine.orderedExercises` / `routine.setExercises(_:)`
- In-progress workouts live in `ActiveWorkoutStore` (wraps `WorkoutDraft` in UserDefaults): saved when the logger is minimised or the app backgrounds, shown as a bar above the tab bar (`ActiveWorkoutAccessory`), cleared on Finish/Discard. Always go through the store, never `WorkoutDraft.save/clear` directly

### Widget Refresh Pattern
```swift
// After saving/deleting workouts or changing the weekly goal:
WidgetRefresher.reloadAll()
```

### HapticManager (Performance Critical)
- Generators are cached and pre-prepared in `init`
- Reduces latency by 40-50ms
- Pattern:
  ```swift
  HapticManager.shared.trigger(.success)
  HapticManager.shared.trigger(.light)
  HapticManager.shared.trigger(.warning)
  ```

---

## Common Patterns & Helpers

### Fetching Workouts for Current Week
```swift
let calendar = Calendar.current
let startOfWeek = calendar.startOfWeek(for: Date())
let endOfWeek = calendar.date(byAdding: .day, value: 7, to: startOfWeek)!

let predicate = #Predicate<WorkoutEntry> { workout in
    workout.workoutDate >= startOfWeek && workout.workoutDate < endOfWeek
}
```

### Weekly Goal Access
```swift
// In Views:
@AppStorage(SharedDefaultsKey.weeklyWorkoutGoal, store: .shared) private var weeklyGoal = 3

// Elsewhere (e.g. widget):
UserDefaults.shared.weeklyWorkoutGoal
```

### Deep Linking
- URL scheme: `tempus://`
- All widgets open to Workouts tab: `tempus://workouts`; the Live Activity opens the workout in progress: `tempus://workout`

### Data Export
- JSON format via Share Sheet
- Export includes: exercises, routines, workouts, settings
- Background thread processing:
  ```swift
  Task.detached {
      let jsonData = try JSONEncoder().encode(data)
      await MainActor.run {
          // Present share sheet
      }
  }
  ```

---

## Build Schemes

### Tempus Dev
- Development build
- Debug configuration
- Additional logging enabled
- Use for daily development

### Tempus
- Production build
- Release configuration
- Optimized performance
- Use for PR final checks

---

## Known Gotchas

1. **iPhone 15 NOT available** - use iPhone 17 simulator
2. **CHANGELOG timing** - Only update after user approves PR, not before
3. **Master branch protection** - Cannot push directly, must use PRs
4. **Widget data lag** - Widgets refresh after midnight + whenever the app saves/deletes workouts or changes the goal (`WidgetRefresher.reloadAll()`)
5. **Exercise deletion** - Exercises used in workouts are archived (not deleted)
6. **Unilateral weight doubling** - Apply 2x multiplier for volume calculations
7. **UK date format** - Always use `Locale(identifier: "en_GB")` for dates
8. **Don't change SwiftData models casually** - There is no `VersionedSchema`/migration plan, and the widget extension opens the same store. Adding a property let the widget migrate the store with its own model hashes and the app then couldn't open it ("Unable to Open Your Data"). Store extra per-workout data in UserDefaults keyed by ID (see `DeloadService`, `WorkoutDurationStore`) unless a proper migration plan is added first

9. **Widget font weights** - Widgets ignore the `weight:` argument of `.system(_:design:weight:)`; use `Font.metric()` or `.weight()`
10. **Stale widget in the app** - An incremental build can leave an old `TempusWidgetExtension.appex` inside the app. If widget changes don't show up, do a clean build
11. **App icons** - `Tempus/AppIcon.icon` (orange) and `AppIcon-Dev.icon` (teal) are Icon Composer documents with SVG layers; change both together

---

## When to Ask User

### Ask First If:
- Significant deviation from requirements-ios.md
- Architectural changes not in spec
- UI/UX differs from Liquid Glass patterns
- Adding new dependencies/frameworks
- Uncertain about design interpretation

### Safe to Proceed:
- Implementation details within requirements
- Variable/function naming
- Code organization
- Standard iOS patterns
- Minor UI adjustments matching design

---

## References

- Full specification: `requirements-ios.md`
- Development workflow: `.claude/workflow.md`
- Platform context: `.claude/project-context.md`
- Roadmap: `ROADMAP.md`
- Widget setup: `WIDGET_BUILD_INSTRUCTIONS.md`
- Version history: `CHANGELOG.md`

---

## Quick Checklist When Completing Work

**Phase 1: Initial PR Creation**

- [ ] **⛔️ Started from master** (`git fetch && git checkout master && git pull`)
- [ ] **⛔️ NOT on master branch** (`git branch` shows feature branch)
- [ ] **⛔️ Builds successfully with iPhone 17 simulator**
- [ ] Code follows requirements-ios.md
- [ ] Debug prints added where helpful (marked with `// DEBUG:`)
- [ ] Changes committed with clear message + Claude Code footer
- [ ] Feature branch pushed to GitHub: `git push -u origin branch-name`
- [ ] **⛔️ PR CREATED IMMEDIATELY** via `gh pr create` (don't wait for user to ask!)
- [ ] **PR URL provided to user** in your response
- [ ] **⛔️ CHANGELOG.md NOT updated yet** (only after user approval)

**Phase 2: After User Approves PR**

- [ ] User tells you "approved" or "lgtm" **in the conversation** (not on GitHub)
- [ ] Checkout feature branch: `git checkout feature/branch-name`
- [ ] Update CHANGELOG.md with comprehensive entry
- [ ] Commit: `git add CHANGELOG.md && git commit -m "Update CHANGELOG.md for [feature]"`
- [ ] Push: `git push` (adds to same PR)
- [ ] Notify user that CHANGELOG is updated and ready to merge
- [ ] User goes to GitHub and merges the single PR containing feature + changelog

**Remember:**
- Always create PR immediately when work is complete
- Wait for user's approval **in the conversation** before updating CHANGELOG
- One PR contains both feature and changelog
- User doesn't need to comment on GitHub - just tell you here

---

Built with 🧡 by Ronak Pattani with [Claude Code](https://claude.com/claude-code)
