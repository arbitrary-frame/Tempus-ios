# Tempus Design Review: iOS 26/27

*December 2026. Based on the code at `0aee907` (deload weeks), screenshots of the Tempus Dev build on the iPhone 17 simulator in light and dark mode, and Apple's current Liquid Glass and HIG guidance.*

---

## 1. Summary

The structure of the app is good. Week-based home, routines, an exercise library and analytics are the right building blocks. "Last Session" chips, ghost placeholders and the deload logic are better than in most lifting apps.

The visual layer is still the October 2025 build with features added on top. iOS 26 and 27 have changed what a native app looks like since then. The biggest gaps:

1. **The design treats glass as decoration.** About 45 `.regularMaterial`/`.ultraThinMaterial` backgrounds are used on content cards. Over a flat background they look like grey boxes, not glass, especially in light mode. Apple's model is the opposite: glass is for the floating control layer (bars, buttons), and content sits on solid surfaces.
2. **The brand orange fails contrast in light mode.** `#FF8F3D` on white is about **2.3:1**. Text needs 4.5:1, and icons or large text need 3:1. This affects "This Week", exercise headers in the logger, "Add Drop", Settings rows and the white "Repeat Set" label on the orange button. Dark mode is fine (about 9:1), so light mode looks washed out.
3. **No design system.** There are two oranges (`Color.accentColor`/brand vs about 35 uses of system `.orange`), 36 hard-coded `font(.system(size:))`, 47 ad-hoc corner radii, and an unused `TempusColors.swift` palette. Each screen ends up looking slightly different: Workouts has a white plain list, Routines and Settings have grey grouped backgrounds, and Exercises has edge-to-edge cards.
4. **The logger looks like a settings form.** You spend most of your time on this screen, and it should be the best-looking part of the app. Right now it's an inset-grouped `List` with `.roundedBorder` text fields.
5. **Motion is basic.** There are springs and a hand-rolled confetti, but no zoom transitions, `symbolEffect`, `numericText` on stats, scroll-driven effects or Reduce Motion support.

Fixing the foundations first (section 4, phase 0) improves every screen before any screen is redesigned.

---

## 2. Platform context: what "best practice" means now

**iOS 26** introduced Liquid Glass. **iOS 27** (WWDC26) refined it rather than replacing it:

- Glass diffuses busy content more, and has darker edges and brighter specular highlights. Apps that use standard components get this automatically.
- A system **transparency slider** goes from ultra-clear to fully tinted. Glass also adapts to Reduce Transparency and Increase Contrast, so custom glass and colours must hold up at both ends.
- A uniform toolbar background appears automatically when content scrolls under the floating bars.
- **The `UIDesignRequiresCompatibility` opt-out is ignored when building for iOS 27.** The new look is mandatory.
- App icons render with selective refraction, and Icon Composer supports multi-layer glass.

Apple's adoption guidance that applies to Tempus:

| Guidance | Tempus today |
|---|---|
| Glass only on the most important *functional* elements; content sits below | Glass/material on content cards, stat tiles and badges (glass on glass) |
| Prefer `.buttonStyle(.glass)` / `.glassProminent` over custom glass | None used |
| Group related custom glass in `GlassEffectContainer` | None used |
| Remove custom backgrounds behind navigation and sheets | Mostly OK |
| Concentric corners: `ConcentricRectangle`, `.rect(corners:isUniform:)` | Fixed radii (12, 20…) |
| Toolbar: group related items, use `ToolbarSpacer`, don't mix text and icons in a group, label every icon | Streak + calendar + add share one glass group; Edit screen mixes "Save" text with icons |
| Tab bar for navigation only; minimise on scroll with `.tabBarMinimizeBehavior(.onScrollDown)` | Not minimising |
| `tabViewBottomAccessory` for persistent "now playing"-style state | Unused. A good fit for an in-progress workout |
| Colours with light, dark **and increased-contrast** variants | `AccentColor` has identical light and dark values and no high-contrast variant |
| App icon: layered artwork in Icon Composer, solid shapes, system effects | `AppIcon.icon` contains a **single flattened screenshot** (see 3.9) |

---

## 3. Findings

### 3.1 Colour

- **Contrast (critical):** orange text and glyphs on light backgrounds are below WCAG minimums. White text on an orange fill also fails.
- **Two oranges:** `accentColor` (#FF8F3D) and system `.orange` (#FF9500) are used interchangeably, for example the week navigator and the weight icon vs the tab tint.
- **Too many semantic colours compete:** orange (brand), green (goal met, positive delta), teal (deload), red (delete) and emoji colour. The workout cards rely on emoji for colour, and emoji render differently from the SF Symbols around them.
- **No tokens:** `TempusColors.swift` defines a palette that is almost unused (`tempusSurface` 0 uses). The comments ("8.2:1 contrast") are only true in dark mode.

**Recommendation:** an asset-catalog colour system with light, dark and increased-contrast variants:

| Token | Purpose | Light | Dark |
|---|---|---|---|
| `brand` | Fills, ring, chart series, prominent button | #FF8F3D | #FF8F3D |
| `brandText` | Orange text/glyphs on light surfaces | ~#C2540A (4.6:1 on white) | #FF9F5A |
| `onBrand` | Text on orange fills | near-black #1A0E05 (≈9:1) | same |
| `positive` / `recovery` / `destructive` | Goal met & up-delta / deload / delete | system green / teal / red | system |

Rule: **orange means "you / action / progress"**. Everything else is greyscale. Teal stays only for deload, green only for "goal met".

### 3.2 Typography

- 36 hard-coded `font(.system(size:))` calls (including the streak badge and widgets) don't scale with Dynamic Type.
- Numbers are the hero of a lifting app, but stats use plain `.title2.bold()` with no `monospacedDigit()`, so values shift width as they change. Only one `.numericText()` transition is used.
- Workout titles duplicate the date: "Push Day - 16 Oct 2026" on the title line and "16 Oct 2026" underneath. Names are auto-generated with the date baked in.

**Recommendation:** a small type scale (Display numerals, Title, Headline, Body, Caption). Use `.fontDesign(.rounded)` plus `.monospacedDigit()` for all metrics, keep SF Pro for text, and show names without the date suffix (the date is already shown).

### 3.3 Surfaces, shape and depth

- Cards use material and shadows on a white plain list (Workouts) but sit on grey grouped backgrounds elsewhere.
- Material badges inside material cards create glass on glass, which reads as muddy grey on grey.
- List separators still show *between* the workout cards (visible line under each card).
- Exercise cards go edge-to-edge with no horizontal inset, unlike every other screen.

**Recommendation:** one background (`systemGroupedBackground`) and one `TempusCard` component (`secondarySystemGroupedBackground`, continuous corners, no shadow in light mode, a subtle 1-px stroke in dark mode). Use one radius scale (card 24, inner 14, chip capsule) and concentric shapes for nested elements. Reserve glass for floating controls only.

### 3.4 Navigation and app shell

- **5 tabs, including Settings.** HIG allows it, but Settings is visited rarely. **Recommend 4 tabs: Workouts · Routines · Exercises · Progress (Analytics)**, with Settings behind a profile/gear button in the Workouts toolbar. Option: make Exercises a `Tab(role: .search)`-style library so search is one tap away.
- Add `.tabBarMinimizeBehavior(.onScrollDown)`.
- **In-progress workout as a `tabViewBottomAccessory`:** while a workout is open or drafted, show a mini bar above the tab bar ("Push Day · 3/5 exercises · 42 min") that expands back into the logger. This replaces the "Resume Unfinished Workout?" alert and matches the Music MiniPlayer pattern.
- **Streak badge** appears in three tab toolbars and shows "🔥 0" when there's no streak, which is a demotivating default. Show it once (Workouts), and hide it or show a neutral state at 0. Replace the emoji with `flame.fill` so it matches the symbol style and tints.
- **Toolbar grouping:** separate the streak (status) from calendar and add (actions) with `ToolbarSpacer`. Make "Save" a `.glassProminent` confirmation action. Replace the `line.3.horizontal` reorder icon with an Edit mode or a menu item, because it reads as a hamburger menu.
- Logging and editing use `.fullScreenCover`. Consider a zoom transition from the workout card (`matchedTransitionSource` + `.navigationTransition(.zoom)`) so it feels like the card opens up.

### 3.5 Workouts (home)

- The week navigator label is ambiguous ("12 Oct" = week *starting* 12 Oct). Use "12–18 Oct". Make the week **swipeable** (paged horizontal scroll or a 7-day strip with dots on workout days) instead of only chevrons. The `.id(weekOffset)` rebuild prevents any transition, so the content jumps.
- Empty past weeks show stats with "0" and nothing below. Add a light empty state ("Rest week" / "No workouts logged").
- **Stat tiles:** each tile spends 50 pt on an icon. Option: one hero card with a **large goal ring** (Activity-style, 3/3 with a satisfying close animation) on the left, and volume and exercises as stacked metrics with deltas on the right. Deltas use 8–9 pt fixed fonts, which are too small.
- **Workout cards** are about 190 pt tall for little information (emoji, 2 badges, title, date). Make them more compact (about 96 pt) and more useful: routine glyph tile, name, relative date, and a one-line summary (e.g. "Bench 75×9 · Incline DB 35×9 · +1"), with PR markers (`trophy.fill`) when a PR was set.
- The custom press effect uses `onLongPressGesture(minimumDuration: .infinity)` on a list row. That fights scroll and swipe gestures. Use a `Button` with a scale `ButtonStyle` instead.

### 3.6 Logging / Edit (top priority)

From the screenshots:

- `.roundedBorder` fields look like iOS 13. Values show as "75.0" instead of "75".
- The minus buttons are vertically misaligned with their fields, and a large empty area sits to their right.
- "Add Drop" repeats under every set, which is noisy. Drop sets are occasional and could live behind a long-press or context menu, or one "＋ Drop" button per exercise.
- Delete exercise is a red trash icon in the section header, easy to tap by mistake. Move it to a menu or swipe.
- No **"set done" state.** Ticking a set off is the most satisfying moment in strength apps (checkmark draw, haptic, row tints). Right now sets are just fields.
- The exercise header is orange text on white (contrast fail).

**Proposed layout:** one card per exercise:

```
┌──────────────────────────────────────────┐
│ Bench Press               ⋯      ⟲ hist │
│ Last: 67.5×9 · 67.5×8 · 67.5×7           │
│                                          │
│  SET   KG        REPS          ✓         │
│  1    [ 75 ]  ×  [ 9 ]        (✓)        │
│  2    [ 75 ]  ×  [ 8 ]        ( )        │
│  3    [ 67.5]  × [ 7 ]  ghost  ( )        │
│                                          │
│  [ Repeat set ]          [ + Set ]       │
└──────────────────────────────────────────┘
```

- Column headers once per exercise. Large rounded monospaced numerals in filled pill fields (no border). Ghost values from last session stay as placeholders.
- A tap on ✓ fills in the ghost values if the fields are empty, marks the set done, draws the checkmark (SF Symbols 7 `.symbolEffect(.drawOn)`), plays a success haptic and tints the row.
- Swipe a set row to delete it. Use a context menu for Drop set, Note and Remove exercise.
- A **floating glass bottom bar** (`safeAreaBar(edge: .bottom)`) shows elapsed time, progress (`3/5 exercises · 9 sets`), "Add exercise" and **Finish**. This replaces the crowded top toolbar.
- Workout name becomes an inline-editable title, and the date becomes a compact chip.
- A finish screen (summary, volume, PRs hit, confetti/keyframe celebration) replaces a plain dismiss.

### 3.7 Routines, Exercises, Settings

- **Routines:** cards have no direct "Start" action. You have to go to Workouts → + → Start from Routine. Add a glass ▶︎ Start button on each card, show the last-done date ("Last: 3 days ago"), and show the next suggested routine first. Use a consistent icon tile (emoji on a tinted circle or an SF Symbol).
- **Exercises:** about 4 rows per screen. Use dense rows (name + muted "Compound · Barbell" text instead of chip capsules), a small muscle-group glyph, and the last lift on the trailing edge ("75 × 9"). Keep sticky section headers aligned with the rows. Inset cards to match the rest of the app.
- **Settings:** this screen is closest to native and should stay standard. Use the default tint instead of custom teal for the deload toggle. Group Import/Export with icons in tinted rounded squares (the Settings.app pattern). Add an app icon picker if alternate icons are made.

### 3.8 Analytics (Progress)

- **Chart honesty bug:** `ConsistencyGraphCard` and `VolumeProgressionCard` use `.interpolationMethod(.catmullRom)`. The curve overshoots: it dips **below 0** after 19 Oct and rises **above the goal line** between two weeks at 3. Use `.monotone`, or better, **bars** for workouts per week (discrete counts) with a goal `RuleMark`.
- Long runs of zero weeks flatten everything. Highlight the selected week, use `chartScrollableAxes(.horizontal)` with a visible domain instead of squeezing all weeks in, and show a summary above each chart ("Avg 2.4/wk · Best 4").
- Add a top **hero row**: streak, goals met, total volume, PRs this month, with `numericText` transitions.
- PR card: replace the 🏆 emoji with a symbol, and make each PR tappable through to the exercise history chart with a zoom transition.

### 3.9 App icon and widgets

- `Tempus/AppIcon.icon` wraps **one flattened PNG** ("Screenshot 2025-10-01…") that already has rounded corners, a drop shadow and a gradient baked in, over a *blue* automatic gradient fill. On iOS 26/27 the system adds its own mask, specular highlights and refraction on top, and there are no proper dark, clear or tinted variants. **Rebuild it in Icon Composer** with an orange background fill and the white "T" (wave crossbar) as a separate vector layer. This is cheap and visible on every launch.
- Widgets use hard-coded sizes and should share the new type scale and colour tokens. They already support `widgetAccentable` and rendering mode, which is good. Check them in clear and tinted home-screen modes.

### 3.10 Motion and haptics

The goal is fewer, better, physical animations.

| Moment | Today | Proposed |
|---|---|---|
| Open workout | Full-screen cover slide | Zoom from card (`matchedTransitionSource` + `.navigationTransition(.zoom)`) |
| Stat changes | Static | `.contentTransition(.numericText(value:))` + `monospacedDigit` |
| Goal reached | 12 dots + `asyncAfter` | Ring close with `keyframeAnimator` (overshoot, glow), `symbolEffect(.bounce)` on the flame, one `.success` haptic |
| Set done | – | Checkmark `drawOn`, row tint, `.impact(weight: .medium)` |
| Add exercise/set | Instant insert | `.transition(.push(from: .bottom).combined(with: .opacity))` |
| Week change | Hard rebuild | Paged slide |
| Cards in long lists | – | Subtle `scrollTransition` (scale/opacity at edges) on the Workouts list only |
| Toolbar morphs | – | `GlassEffectContainer` + `glassEffectID` when Finish/Add buttons appear |

Also:
- **Respect Reduce Motion** (0 checks today). Fall back to cross-fades.
- Keep `HapticManager`, because the pre-warmed generators are a deliberate latency win. Where feedback is tied to a state change, `.sensoryFeedback(_:trigger:)` is the more declarative option.

### 3.11 Accessibility

- Only 3 `accessibilityLabel`s. Icon-only toolbar buttons (calendar, plus, reorder, trash, history) need labels.
- Fixed font sizes and contrast issues are covered above.
- Test with Larger Text (AX sizes), Increase Contrast, Reduce Transparency, and the iOS 27 transparency slider at both ends.

### 3.12 Clean-up found along the way

`SimpleStatsCard`, `WorkoutStatsCard` and `WeekNavigationView` in `WorkoutsListView.swift`, and most of `TempusColors.swift`, are unused. Remove them as part of the foundations work.

---

## 4. Decisions (agreed 7 Dec 2026)

| # | Decision |
|---|---|
| 1 | **4 tabs:** Workouts · Routines · Exercises · **Progress** (renamed from Analytics). Settings moves to a gear button in the Workouts toolbar. |
| 2 | **Dark-first.** Design and tune for dark mode first. Light mode stays fully supported with fixed contrast. The theme setting stays. |
| 3 | ~~"Set done" tick~~: dropped after trying it in Phase 2, because it slowed down quick entry. Sets stay as plain fields with the one-tap fill from last session. |
| 4 | **SF Symbols on tinted tiles** replace emoji for routines and workouts. Add an optional `symbolName` to `WorkoutRoutine` (additive, so SwiftData migrates it automatically). Existing emoji map to a default symbol, and the picker switches to symbols. |
| 5 | **Rebuild the existing "T" icon** as layered artwork in Icon Composer, with default, dark, clear and tinted variants. |

---

## 5. Backlog

Each phase is one feature branch and PR from `master`, in this order. Items marked ⚡ are quick wins that can go in the first PR.

### Phase 0: Foundations (`feature/design-foundations`)
- [x] Colour asset sets with light, dark and increased-contrast variants: `AccentColor` (light #BF530A / dark #FF8F3D), `Positive`, `Recovery`. Added to both the app and widget catalogs. All system `.orange`/`.green`/`.teal` replaced.
- [x] Surfaces in `DesignSystem.swift`: `appBackground`, `cardBackground`, `insetBackground` (system grouped colours, so dark mode is true black).
- [x] `Font.metric()` (rounded, monospaced digits, Dynamic Type). Text uses text styles; the only fixed sizes left are decorative glyphs (onboarding heroes, empty-chart icons, emoji picker grid).
- [x] `Spacing` and `Radius` constants, plus the `.tempusCard()` and `.tempusTile()` modifiers.
- [x] One app background on every tab. Removed material and shadows from content cards and badges (no glass on glass). Exercises now use standard inset grouped rows. Preset browser bottom bars use `safeAreaBar`.
- [x] ⚡ Chart interpolation `.catmullRom` → `.monotone`. Switching to bars is planned for Phase 5.
- [x] ⚡ Weight formatting: "75" not "75.0" (`TempusFormat`). Duplicate volume formatters consolidated.
- [x] ⚡ Hidden list separators between workout cards. The deload banner is now an inset card.
- [x] ⚡ Accessibility labels on all 31 icon-only buttons.
- [x] Removed dead code: `SimpleStatsCard`, `WorkoutStatsCard`, `WeekNavigationView`, `TempusColors.swift`.

### Phase 1: App shell (`feature/app-shell-redesign`)
- [x] `Tab` API with 4 tabs (`AppTab` enum). Analytics renamed to Progress. Settings opens as a sheet from a gear on the Workouts toolbar, with a system close button.
- [x] `.tabBarMinimizeBehavior(.onScrollDown)`.
- [x] Toolbar grouping: on Workouts the gear sits leading and the streak (status) is separated from calendar and add (actions) with `ToolbarSpacer`. In the logger and editor, Save gets its own `.glassProminent` group and greys out while disabled.
- [x] Streak badge on Workouts only, using `flame.fill`. At 0 it shows an outline flame with no number. Added a VoiceOver label and a `numericText` transition.
- [x] Deep link (`tempus://workouts`) and onboarding hand-off moved to `AppTab`.

### Phase 2: Logger redesign (`feature/logger-redesign`)
- [x] `ExerciseCardSection`: one inset-grouped card per exercise. Tapping the name opens Lift History, the trash icon removes the exercise in one tap, and long-pressing the header gives Add Note. The card also has last-session chips, column headings and pill numeric fields with ghost values.
- [x] ~~Set-done tick (`isCompleted`)~~ was tried and then dropped at your request because ticking every set slowed down entry. The ✓ is back to the one-tap "fill from last session" button, which shows only on empty sets.
- [x] Each set is its own row, so you can swipe to delete it. The long-press menu has Add Drop Set, Remove Drop Set and Delete Set. The per-set "Add Drop" button is gone.
- [x] `LoggingBottomBar` (`safeAreaBar`): elapsed time (today only), "6 sets · 3 exercises", Add Exercise and Finish. It hides while typing.
- [x] New workouts are named "Push Day" / "Workout" without a date suffix, and the date no longer rewrites the name.
- [x] Finish summary screen: duration, volume, sets, exercises and new PRs (`AnalyticsService.newPersonalRecords`).
- [x] `WorkoutEditView` uses the same cards.

### Phase 3: In-progress workout accessory (`feature/workout-accessory`)
- [x] `ActiveWorkoutStore` (observable, wraps the existing `WorkoutDraft` in UserDefaults) is the single source for the workout in progress.
- [x] `ActiveWorkoutAccessory` (`tabViewBottomAccessory`): routine name, sets and exercises, and a live timer for today's workouts. It goes compact when the tab bar minimises. Tap to reopen the logger; long-press to Resume or Discard (with a confirmation).
- [x] Logger toolbar: ⌄ Minimise (empty workouts just close), ↑↓ Reorder and 🗑 Discard, each one tap.
- [x] Replaces the "Resume Unfinished Workout?" alert. A draft left when the app closes now shows in the bar.
- [x] Starting another workout from Workouts, Routines or the calendar asks to Resume or "Discard and Start New". In the calendar sheet there's no Resume option; you resume from the bar.

### Phase 3b: Workout Live Activity (`feature/workout-live-activity`)
Builds on `ActiveWorkoutStore` from Phase 3.
- [x] `WorkoutActivityAttributes` is shared with the widget extension. `WorkoutLiveActivity` renders the Lock Screen and the Dynamic Island (compact, minimal and expanded): workout name, a system-rendered elapsed timer, and sets and exercises logged.
- [x] `WorkoutActivityController` starts the activity when the logger opens for today, updates it as sets are logged or the name changes, and ends it on Finish or Discard (via `ActiveWorkoutStore.clear()`). On launch it reconciles: it restarts the activity for today's draft, or ends any stale one.
- [x] Tapping it opens `tempus://workout`, which reopens the logger, or does nothing if the logger is already on screen.
- [x] `NSSupportsLiveActivities` is set in the app's build settings. ActivityKit needs no privacy-manifest change.
- The rest timer stays parked. This activity covers the workout only.

### Phase 4: Workouts home (`feature/workouts-home-redesign`)
- [x] Hero card: large goal ring with volume and exercise metrics, readable deltas, and `numericText` transitions.
- [x] Swipeable weeks with a range label ("12–18 Oct") and an empty-week state.
- [x] Compact workout cards: symbol tile, name, relative date, top-lift summary line, PR marker.
- [x] `Button` with a scale `ButtonStyle` instead of the `onLongPressGesture` press hack.
- [x] Zoom transition from card to workout (`matchedTransitionSource` + `.navigationTransition(.zoom)`).

### Phase 5: Progress (`feature/progress-redesign`)
- [x] Summary tiles: current streak, weeks the goal was met, volume this month, PRs this month.
- [x] Workouts per week as bars (green when the goal is met) with a dashed goal `RuleMark`. Weekly volume as a monotone line. Both scroll sideways past 12 weeks, show "Avg · Best" summaries and a drag-to-select readout.
- [x] PR card uses an SF Symbol instead of 🏆; each PR opens that exercise's history with a zoom transition.
- [x] Searchable **Lifts** list (every logged exercise, most recent first, with its last top set) opening `ExerciseHistoryView`. This is what the Exercises tab was used for (revised plan, 2026-12-07).

### Revised plan (2026-12-07, from how the app is actually used)
The Routines and Exercises tabs are rarely opened: routines are started from the Workouts tab, and exercises are opened only to see a lift's progress (now in Progress → Lifts). Decisions:
- **3 tabs:** Workouts · Progress · Library (Routines and Exercises behind a toggle). Supersedes the 4-tab decision.
- **Save routines from a workout:** logger ⋯ menu with Save as Routine… and Update "Routine"; remove the post-Finish "routine changed" alert.
- **Already shipped in #82:** routine archive, Start Workout menu instead of the + button.
- **Schema changes need a migration plan first** (see CLAUDE.md, Known Gotchas #8). Routine symbols would need a stored field, so they wait for that, or stay emoji.

### Phase 6: Navigation & routines (`feature/library-and-routines`)
- [x] 3 tabs with Library (Routines / Exercises toggle in the nav bar).
- [x] Logger ⋯ menu: Save as Routine… and Update "Routine" (shown when the workout's exercises differ); Discard moved into the menu; routine-changed alert removed.
- [x] Exercise picker shows each lift's last top set on the trailing edge.
- [x] Settings rows with icons on tinted rounded squares, and system tint on toggles.
- [ ] (Deferred) Routine symbols instead of emoji: needs a SwiftData migration plan.

### Phase 7: Motion & delight (`feature/motion-pass`)
- [x] Goal reached: the ring pops and glows green once (`keyframeAnimator`) and the ✓ bounces; the streak flame bounces when it changes, and is grey until this week's goal is met, then orange. The summary shows a Weekly Goal Met card. Replaces the particle burst and its `Task.sleep`.
- [x] Sets and drop sets animate in and out as list rows; set numbers count when renumbered; goal card and Progress tiles count to new values.
- [x] Logger bottom bar is one `GlassEffectContainer`: while typing the progress capsule folds away and + morphs into its floating spot (`glassEffectID`).
- [x] Reduce Motion: weeks cross-fade instead of sliding, no ring pop (haptic only), no number-count animations; SF Symbol effects adapt on their own.

### Phase 8: Icon & widgets (`feature/icon-and-widgets`)
- [x] Lock Screen goal ring (`accessoryCircular` on the Workout Goal widget): a ring towards the weekly goal with "2/3", or a ✓ when the goal is met. Tap to open Tempus. Shipped early, separately from this phase.
- [x] Layered Icon Composer icon (`Tempus/AppIcon.icon`): orange gradient plus vector crossbar, wave and stem layers, with a dark variant; clear and tinted are derived by the system. `AppIcon-Dev.icon` is the same mark in teal. The empty icon sets are gone.
- [x] Widgets on the new tokens and type scale (`DesignSystem.swift` is compiled into the widget target). Weekly Stats mirrors the goal card. Checked in default, dark, clear and tinted.

### Verification for every phase
- Build `Tempus Dev` for the iPhone 17 simulator.
- Screenshots in light and dark.
- Check Larger Text (AX sizes), Increase Contrast, Reduce Transparency and Reduce Motion.

---

### Sources
- [Apple – Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)
- [Apple HIG – Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)
- [Apple HIG – Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars)
- [WWDC25 – Build a SwiftUI app with the new design](https://developer.apple.com/videos/play/wwdc2025/323/)
- [MacRumors – How Liquid Glass is changing in iOS 27](https://www.macrumors.com/2026/06/10/how-liquid-glass-is-changing-in-ios-27/)
- [Tom's Guide – iOS 27 refined Liquid Glass](https://www.tomsguide.com/phones/iphones/ios-27-has-a-bunch-of-changes-including-a-refined-liquid-glass-design-but-how-much-has-changed-from-ios-26)
