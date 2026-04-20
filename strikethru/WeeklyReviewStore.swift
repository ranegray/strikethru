//
//  WeeklyReviewStore.swift
//  strikethru
//

import Foundation
import Observation

enum WeeklyReviewStage: Int, Codable, CaseIterable {
    case clarifyInbox
    case reviewLists
    case reviewProjects

    var label: String {
        switch self {
        case .clarifyInbox: "Stage 1"
        case .reviewLists: "Stage 2"
        case .reviewProjects: "Stage 3"
        }
    }

    var title: String {
        switch self {
        case .clarifyInbox: "Clarify Inbox"
        case .reviewLists: "Review Lists"
        case .reviewProjects: "Review Projects"
        }
    }
}

struct WeeklyReviewSnapshot: Codable, Equatable {
    var weekKey: String
    var startedAt: Date
    var stage: WeeklyReviewStage
    var reviewedProjectIDs: [UUID]
}

enum ReviewCalendar {
    static func startOfReviewWeek(for date: Date, calendar: Calendar) -> Date {
        let startOfDay = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: startOfDay)
        let daysFromMonday = (weekday + 5) % 7
        return calendar.date(byAdding: .day, value: -daysFromMonday, to: startOfDay) ?? startOfDay
    }

    static func endOfReviewWeek(for date: Date, calendar: Calendar) -> Date {
        let start = startOfReviewWeek(for: date, calendar: calendar)
        let nextWeek = calendar.date(byAdding: .day, value: 7, to: start) ?? start
        return nextWeek.addingTimeInterval(-1)
    }

    static func weekKey(for date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: startOfReviewWeek(for: date, calendar: calendar))
    }

    static func previousWeekKey(relativeTo date: Date, calendar: Calendar) -> String {
        let previousWeek = calendar.date(byAdding: .day, value: -7, to: date) ?? date
        return weekKey(for: previousWeek, calendar: calendar)
    }
}

@MainActor
@Observable
final class WeeklyReviewStore {
    private static let snapshotKey = "strikethru.weeklyReview.snapshot"
    private static let lastCompletedWeekKeyKey = "strikethru.weeklyReview.lastCompletedWeekKey"
    private static let streakCountKey = "strikethru.weeklyReview.streakCount"

    private let defaults: UserDefaults
    private let now: () -> Date
    private var calendar: Calendar

    private(set) var snapshot: WeeklyReviewSnapshot?
    private(set) var lastCompletedWeekKey: String?
    private(set) var streakCount: Int = 0

    init(
        defaults: UserDefaults = .standard,
        calendar: Calendar = .current,
        now: @escaping () -> Date = Date.init
    ) {
        self.defaults = defaults
        self.now = now
        self.calendar = calendar
        reload()
    }

    var currentWeekKey: String {
        ReviewCalendar.weekKey(for: now(), calendar: calendar)
    }

    var currentStage: WeeklyReviewStage? {
        snapshot?.stage
    }

    var dueDate: Date {
        ReviewCalendar.endOfReviewWeek(for: now(), calendar: calendar)
    }

    var isInProgress: Bool {
        snapshot?.weekKey == currentWeekKey
    }

    var isCompletedThisWeek: Bool {
        lastCompletedWeekKey == currentWeekKey
    }

    var cardTitle: String {
        if isCompletedThisWeek { return "Done This Week" }
        if isInProgress { return "In Progress" }
        return "Due Sunday"
    }

    var cardSubtitle: String {
        if isCompletedThisWeek {
            return streakCount == 1 ? "1 week streak" : "\(streakCount) week streak"
        }
        if let snapshot {
            return snapshot.stage.title
        }
        return streakCount == 0 ? "Start your first review" : "Streak \(streakCount)"
    }

    func reload() {
        streakCount = defaults.integer(forKey: Self.streakCountKey)
        lastCompletedWeekKey = defaults.string(forKey: Self.lastCompletedWeekKeyKey)

        if let data = defaults.data(forKey: Self.snapshotKey),
           let decoded = try? JSONDecoder().decode(WeeklyReviewSnapshot.self, from: data),
           decoded.weekKey == currentWeekKey {
            snapshot = decoded
        } else {
            snapshot = nil
            defaults.removeObject(forKey: Self.snapshotKey)
        }
    }

    func beginReviewIfNeeded() {
        reload()
        guard !isCompletedThisWeek else { return }
        guard snapshot == nil else { return }
        snapshot = WeeklyReviewSnapshot(
            weekKey: currentWeekKey,
            startedAt: now(),
            stage: .clarifyInbox,
            reviewedProjectIDs: []
        )
        persistSnapshot()
    }

    func setStage(_ stage: WeeklyReviewStage) {
        guard var snapshot else { return }
        snapshot.stage = stage
        self.snapshot = snapshot
        persistSnapshot()
    }

    func isProjectReviewed(_ id: UUID) -> Bool {
        snapshot?.reviewedProjectIDs.contains(id) == true
    }

    func markProjectReviewed(_ id: UUID) {
        guard var snapshot else { return }
        if snapshot.reviewedProjectIDs.contains(id) == false {
            snapshot.reviewedProjectIDs.append(id)
            self.snapshot = snapshot
            persistSnapshot()
        }
    }

    func finishCurrentWeek() {
        let currentWeekKey = currentWeekKey
        let previousWeekKey = ReviewCalendar.previousWeekKey(relativeTo: now(), calendar: calendar)

        if lastCompletedWeekKey == previousWeekKey {
            streakCount += 1
        } else if lastCompletedWeekKey != currentWeekKey {
            streakCount = 1
        }

        lastCompletedWeekKey = currentWeekKey
        snapshot = nil

        defaults.set(lastCompletedWeekKey, forKey: Self.lastCompletedWeekKeyKey)
        defaults.set(streakCount, forKey: Self.streakCountKey)
        defaults.removeObject(forKey: Self.snapshotKey)
    }

    private func persistSnapshot() {
        guard let snapshot else {
            defaults.removeObject(forKey: Self.snapshotKey)
            return
        }
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: Self.snapshotKey)
        }
    }
}
