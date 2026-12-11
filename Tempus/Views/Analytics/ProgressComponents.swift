//
//  ProgressComponents.swift
//  Tempus
//
//  Building blocks for the Progress tab: summary tiles, weekly workout bars, weekly
//  volume and the searchable list of lifts.
//

import Charts
import SwiftUI

// MARK: - Weekly series

/// Workouts and volume for one calendar week
struct WeekPoint: Identifiable {
    let weekStart: Date
    let workouts: Int
    let volume: Double
    /// Marked as a deload week, so lower numbers are expected
    var isDeload: Bool = false
    var id: Date { weekStart }
    var weekEnd: Date { weekStart.addingTimeInterval(weekSeconds) }
}

enum ProgressData {
    /// Every week from the first workout's week to this week, including empty ones
    static func weeks(from workouts: [WorkoutEntry], deloadWeeksRaw: String = "", calendar: Calendar = .current) -> [WeekPoint] {
        guard let first = workouts.map(\.workoutDate).min() else { return [] }
        var counts: [Date: Int] = [:]
        var volumes: [Date: Double] = [:]
        for workout in workouts {
            let week = calendar.startOfWeek(for: workout.workoutDate)
            counts[week, default: 0] += 1
            volumes[week, default: 0] += workout.totalVolume
        }

        var points: [WeekPoint] = []
        var week = calendar.startOfWeek(for: first)
        let thisWeek = calendar.startOfWeek(for: Date())
        while week <= thisWeek {
            points.append(WeekPoint(
                weekStart: week,
                workouts: counts[week] ?? 0,
                volume: volumes[week] ?? 0,
                isDeload: DeloadService.isDeloadWeek(week, raw: deloadWeeksRaw)
            ))
            guard let next = calendar.date(byAdding: .weekOfYear, value: 1, to: week) else { break }
            week = next
        }
        return points
    }

    /// PRs (beating an earlier best, so not first sessions) set this calendar month
    static func personalRecordsThisMonth(workouts: [WorkoutEntry], calendar: Calendar = .current) -> Int {
        let exerciseIDs = Set(workouts.flatMap { $0.exercisesData.map(\.exerciseID) })
        return exerciseIDs.reduce(0) { total, id in
            let records = AnalyticsService.detectPersonalRecords(for: id, in: workouts).dropFirst()
            return total + records.filter { calendar.isDate($0.date, equalTo: Date(), toGranularity: .month) }.count
        }
    }

    static func volumeThisMonth(workouts: [WorkoutEntry], calendar: Calendar = .current) -> Double {
        workouts
            .filter { calendar.isDate($0.workoutDate, equalTo: Date(), toGranularity: .month) }
            .reduce(0) { $0 + $1.totalVolume }
    }

    /// "12–18 Oct"
    static func weekLabel(_ weekStart: Date) -> String {
        WeekHeader.rangeText(for: weekStart)
    }
}

// MARK: - Summary tiles

struct ProgressSummaryGrid: View {
    let streak: Int
    let goalsMet: Int
    let monthVolume: Double
    let monthPRs: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: Spacing.sm), GridItem(.flexible(), spacing: Spacing.sm)], spacing: Spacing.sm) {
            tile(value: "\(streak)", unit: streak == 1 ? "week" : "weeks", label: "Current streak", icon: "flame.fill", numeric: Double(streak))
            tile(value: "\(goalsMet)", unit: goalsMet == 1 ? "week" : "weeks", label: "Goal met", icon: "checkmark.seal.fill", numeric: Double(goalsMet))
            tile(value: TempusFormat.volume(monthVolume), unit: "kg", label: "Volume this month", icon: "scalemass.fill", numeric: monthVolume)
            tile(value: "\(monthPRs)", unit: monthPRs == 1 ? "PR" : "PRs", label: "PRs this month", icon: "trophy.fill", numeric: Double(monthPRs))
        }
        .animation(reduceMotion ? nil : .snappy, value: streak)
        .animation(reduceMotion ? nil : .snappy, value: goalsMet)
        .animation(reduceMotion ? nil : .snappy, value: monthVolume)
        .animation(reduceMotion ? nil : .snappy, value: monthPRs)
    }

    private func tile(value: String, unit: String, label: String, icon: String, numeric: Double) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.metric(.title2))
                    .contentTransition(.numericText(value: numeric))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(unit)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tempusCard(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Chart card chrome

/// Title, one-line summary, an optional selection readout and the chart
private struct ChartCard<Content: View>: View {
    let title: String
    let summary: String
    let readout: String?
    /// Shows the deload legend under the chart
    var showsDeloadLegend: Bool = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(readout ?? summary)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(readout == nil ? .secondary : .primary)
                    .contentTransition(.opacity)
                    .animation(.snappy, value: readout)
            }
            content

            if showsDeloadLegend {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.recovery.opacity(0.25))
                        .frame(width: 12, height: 12)
                    Text("Deload week")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tempusCard()
    }
}

/// Faint teal band behind a deload week
private func deloadBand(_ week: WeekPoint) -> some ChartContent {
    RectangleMark(
        xStart: .value("Week start", week.weekStart),
        xEnd: .value("Week end", week.weekEnd)
    )
    .foregroundStyle(Color.recovery.opacity(0.12))
}

/// How many weeks the charts show at once; older weeks scroll into view
private let visibleWeeks = 12
private let weekSeconds: TimeInterval = 7 * 24 * 60 * 60

/// Scroll sideways only when there are more weeks than fit; otherwise show exactly the weeks there are
private struct WeekScrolling: ViewModifier {
    let weekCount: Int
    let initialWeek: Date?

    func body(content: Content) -> some View {
        if weekCount > visibleWeeks {
            content
                .chartScrollableAxes(.horizontal)
                .chartXVisibleDomain(length: weekSeconds * Double(visibleWeeks))
                .chartScrollPosition(initialX: initialWeek ?? Date())
        } else {
            content
        }
    }
}

// MARK: - Workouts per week

struct WeeklyWorkoutsChartCard: View {
    let weeks: [WeekPoint]
    let weeklyGoal: Int
    @State private var selectedDate: Date?

    private var selectedWeek: WeekPoint? {
        guard let selectedDate else { return nil }
        let week = Calendar.current.startOfWeek(for: selectedDate)
        return weeks.first { $0.weekStart == week }
    }

    /// "Avg 2.4/wk · Best 4 · Goal met 6 of 10"
    private var summary: String {
        guard !weeks.isEmpty else { return "" }
        let total = weeks.reduce(0) { $0 + $1.workouts }
        let average = Double(total) / Double(weeks.count)
        let best = weeks.map(\.workouts).max() ?? 0
        let met = weeks.filter { $0.workouts >= weeklyGoal }.count
        return "Avg \(average.formatted(.number.precision(.fractionLength(1))))/wk · Best \(best) · Goal met \(met) of \(weeks.count)"
    }

    private var readout: String? {
        guard let week = selectedWeek else { return nil }
        return "\(ProgressData.weekLabel(week.weekStart)) · \(week.workouts) workout\(week.workouts == 1 ? "" : "s")\(week.isDeload ? " · Deload" : "")"
    }

    var body: some View {
        ChartCard(title: "Workouts per Week", summary: summary, readout: readout, showsDeloadLegend: weeks.contains(where: \.isDeload)) {
            Chart {
                ForEach(weeks.filter(\.isDeload)) { week in
                    deloadBand(week)
                }

                ForEach(weeks) { week in
                    BarMark(
                        x: .value("Week", week.weekStart, unit: .weekOfYear),
                        y: .value("Workouts", week.workouts)
                    )
                    .foregroundStyle(week.workouts >= weeklyGoal ? Color.positive : Color.accentColor)
                    .cornerRadius(4)
                    .opacity(selectedWeek == nil || selectedWeek?.id == week.id ? 1 : 0.35)
                }

                RuleMark(y: .value("Goal", weeklyGoal))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(.secondary)
                    .annotation(position: .top, alignment: .leading) {
                        Text("Goal \(weeklyGoal)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
            }
            .chartYScale(domain: 0...max(weeklyGoal + 1, (weeks.map(\.workouts).max() ?? 0) + 1))
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .weekOfYear, count: weeks.count > 6 ? 2 : 1)) { _ in
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated), centered: true)
                }
            }
            .modifier(WeekScrolling(weekCount: weeks.count, initialWeek: weeks.suffix(visibleWeeks).first?.weekStart))
            .chartXSelection(value: $selectedDate)
            .frame(height: 200)
            .accessibilityLabel("Workouts per week")
            .accessibilityValue(summary)
        }
    }
}

// MARK: - Volume per week

struct WeeklyVolumeChartCard: View {
    let weeks: [WeekPoint]
    @State private var selectedDate: Date?

    private var selectedWeek: WeekPoint? {
        guard let selectedDate else { return nil }
        let week = Calendar.current.startOfWeek(for: selectedDate)
        return weeks.first { $0.weekStart == week }
    }

    /// Normal training weeks only, so rest and deload weeks don't drag the average down
    private var trainedWeeks: [WeekPoint] { weeks.filter { $0.volume > 0 && !$0.isDeload } }

    private var summary: String {
        guard !trainedWeeks.isEmpty else { return "No volume logged yet" }
        let average = trainedWeeks.reduce(0) { $0 + $1.volume } / Double(trainedWeeks.count)
        let best = trainedWeeks.map(\.volume).max() ?? 0
        return "Avg \(TempusFormat.volume(average)) kg/wk · Best \(TempusFormat.volume(best)) kg"
    }

    private var readout: String? {
        guard let week = selectedWeek else { return nil }
        return "\(ProgressData.weekLabel(week.weekStart)) · \(TempusFormat.volume(week.volume)) kg\(week.isDeload ? " · Deload" : "")"
    }

    var body: some View {
        ChartCard(title: "Weekly Volume", summary: summary, readout: readout, showsDeloadLegend: weeks.contains(where: \.isDeload)) {
            Chart {
                ForEach(weeks.filter(\.isDeload)) { week in
                    deloadBand(week)
                }

                ForEach(weeks) { week in
                    AreaMark(
                        x: .value("Week", week.weekStart, unit: .weekOfYear),
                        y: .value("Volume", week.volume)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentColor.opacity(0.25), Color.accentColor.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Week", week.weekStart, unit: .weekOfYear),
                        y: .value("Volume", week.volume)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(Color.accentColor)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                }

                if let week = selectedWeek {
                    RuleMark(x: .value("Selected", week.weekStart, unit: .weekOfYear))
                        .foregroundStyle(.secondary.opacity(0.5))
                    PointMark(
                        x: .value("Week", week.weekStart, unit: .weekOfYear),
                        y: .value("Volume", week.volume)
                    )
                    .foregroundStyle(Color.accentColor)
                    .symbolSize(60)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let volume = value.as(Double.self) {
                            Text(TempusFormat.volume(volume))
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .weekOfYear, count: weeks.count > 6 ? 2 : 1)) { _ in
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated), centered: true)
                }
            }
            .modifier(WeekScrolling(weekCount: weeks.count, initialWeek: weeks.suffix(visibleWeeks).first?.weekStart))
            .chartXSelection(value: $selectedDate)
            .frame(height: 200)
            .accessibilityLabel("Weekly volume")
            .accessibilityValue(summary)
        }
    }
}

// MARK: - Lifts

/// One exercise you've logged, with its most recent top set
struct LiftSummary: Identifiable {
    let exercise: Exercise
    let lastDate: Date
    let lastTopSet: WeightRep?
    let sessions: Int
    var id: UUID { exercise.id }

    /// Lifts with logged sets, most recently trained first
    static func all(workouts: [WorkoutEntry], exercises: [Exercise]) -> [LiftSummary] {
        let library = Dictionary(exercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var latest: [UUID: (date: Date, top: WeightRep?)] = [:]
        var sessions: [UUID: Int] = [:]

        for workout in workouts {
            for data in workout.exercisesData {
                let logged = data.allWeightReps.filter { $0.weight > 0 || $0.reps > 0 }
                guard !logged.isEmpty else { continue }
                sessions[data.exerciseID, default: 0] += 1
                if latest[data.exerciseID].map({ workout.workoutDate > $0.date }) ?? true {
                    let top = logged.max { ($0.weight, $0.reps) < ($1.weight, $1.reps) }
                    latest[data.exerciseID] = (workout.workoutDate, top)
                }
            }
        }

        return latest.compactMap { id, value in
            guard let exercise = library[id] else { return nil }
            return LiftSummary(exercise: exercise, lastDate: value.date, lastTopSet: value.top, sessions: sessions[id] ?? 0)
        }
        .sorted { $0.lastDate > $1.lastDate }
    }
}

struct LiftRow: View {
    let lift: LiftSummary

    private var topSetText: String {
        guard let top = lift.lastTopSet else { return "" }
        return top.weight > 0 ? "\(TempusFormat.weight(top.weight))kg × \(top.reps)" : "\(top.reps) reps"
    }

    private var lastText: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(lift.lastDate) { return "Today" }
        if calendar.isDateInYesterday(lift.lastDate) { return "Yesterday" }
        return lift.lastDate.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "en_GB")))
    }

    var body: some View {
        HStack(spacing: Spacing.sm) {
            VStack(alignment: .leading, spacing: 2) {
                Text(lift.exercise.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text("\(lift.exercise.muscleGroup) · \(lift.sessions) session\(lift.sessions == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: Spacing.xs)

            VStack(alignment: .trailing, spacing: 2) {
                Text(topSetText)
                    .font(.metric(.subheadline, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(lastText)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Spacing.xs)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
