import Foundation
import Testing
@testable import strikethru

@MainActor
@Suite("Weekly Review Store")
struct WeeklyReviewStoreTests {
    @Test("Weekly review starts in stage 1 when no run exists")
    func reviewStartsInStageOne() {
        let defaults = makeDefaults(#function)
        let now = date(2026, 4, 6, 9)
        let store = WeeklyReviewStore(defaults: defaults, now: { now })

        store.beginReviewIfNeeded()

        #expect(store.snapshot?.stage == .clarifyInbox)
        #expect(store.snapshot?.weekKey == ReviewCalendar.weekKey(for: now, calendar: .current))
    }

    @Test("In-progress review resumes stage and reviewed project IDs")
    func inProgressReviewResumes() {
        let defaults = makeDefaults(#function)
        let now = date(2026, 4, 8, 11)
        let reviewedID = UUID()

        let firstStore = WeeklyReviewStore(defaults: defaults, now: { now })
        firstStore.beginReviewIfNeeded()
        firstStore.setStage(.reviewProjects)
        firstStore.markProjectReviewed(reviewedID)

        let secondStore = WeeklyReviewStore(defaults: defaults, now: { now })

        #expect(secondStore.snapshot?.stage == .reviewProjects)
        #expect(secondStore.isProjectReviewed(reviewedID))
    }

    @Test("Completing consecutive weeks increments streak")
    func consecutiveWeeksIncrementStreak() {
        let defaults = makeDefaults(#function)

        let weekOne = WeeklyReviewStore(defaults: defaults, now: { date(2026, 4, 6, 9) })
        weekOne.beginReviewIfNeeded()
        weekOne.finishCurrentWeek()

        let weekTwo = WeeklyReviewStore(defaults: defaults, now: { date(2026, 4, 13, 9) })
        weekTwo.beginReviewIfNeeded()
        weekTwo.finishCurrentWeek()

        #expect(weekTwo.streakCount == 2)
    }

    @Test("Skipping a week resets streak")
    func skippingWeekResetsStreak() {
        let defaults = makeDefaults(#function)

        let weekOne = WeeklyReviewStore(defaults: defaults, now: { date(2026, 4, 6, 9) })
        weekOne.beginReviewIfNeeded()
        weekOne.finishCurrentWeek()

        let weekThree = WeeklyReviewStore(defaults: defaults, now: { date(2026, 4, 20, 9) })
        weekThree.beginReviewIfNeeded()
        weekThree.finishCurrentWeek()

        #expect(weekThree.streakCount == 1)
    }

    @Test("Due logic uses Monday through Sunday boundaries")
    func dueLogicUsesMondaySundayBoundaries() {
        let calendar = Calendar.current
        let wednesday = date(2026, 4, 8, 12)

        let start = ReviewCalendar.startOfReviewWeek(for: wednesday, calendar: calendar)
        let end = ReviewCalendar.endOfReviewWeek(for: wednesday, calendar: calendar)
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"

        #expect(formatter.string(from: start) == "Monday")
        #expect(formatter.string(from: end) == "Sunday")

        let store = WeeklyReviewStore(defaults: makeDefaults("\(#function)-state"), now: { wednesday })
        #expect(store.cardTitle == "Due Sunday")
    }

    private func makeDefaults(_ name: String) -> UserDefaults {
        let suite = "strikethru.tests.\(name).\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}
