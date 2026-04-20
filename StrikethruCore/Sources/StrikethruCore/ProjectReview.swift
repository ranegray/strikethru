import Foundation

public enum ProjectReviewDecision: String, Sendable {
    case keepActive
    case moveToSomeday
    case complete
}

public extension Project {
    var activeTasks: [Task] {
        (tasks ?? []).filter { $0.status == .active }
    }

    var completedTasks: [Task] {
        (tasks ?? []).filter { $0.status == .done }
    }

    var hasActiveNextAction: Bool {
        activeTasks.isEmpty == false
    }

    func isReviewDue(on date: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard status != .completed else { return false }
        guard let lastReviewedAt else { return true }
        let startOfLastReview = calendar.startOfDay(for: lastReviewedAt)
        guard let dueDate = calendar.date(byAdding: .day, value: reviewCadence.dayInterval, to: startOfLastReview) else {
            return true
        }
        return dueDate <= calendar.startOfDay(for: date)
    }

    func nextReviewDueDate(calendar: Calendar = .current) -> Date? {
        guard let lastReviewedAt else { return nil }
        return calendar.date(byAdding: .day, value: reviewCadence.dayInterval, to: calendar.startOfDay(for: lastReviewedAt))
    }

    func applyReviewDecision(
        _ decision: ProjectReviewDecision,
        at date: Date = Date()
    ) {
        switch decision {
        case .keepActive:
            status = .active
        case .moveToSomeday:
            status = .somedayMaybe
        case .complete:
            status = .completed
            for task in tasks ?? [] where task.status == .active {
                task.status = .done
            }
        }
        lastReviewedAt = date
    }
}
