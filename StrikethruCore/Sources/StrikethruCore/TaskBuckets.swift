import Foundation

public enum TaskBuckets {
    private static func shouldIncludeInList(_ task: Task) -> Bool {
        guard task.status == .active else { return false }
        guard let project = task.project else { return true }
        return project.status == .active
    }

    public static func overdue(in tasks: [Task]) -> [Task] {
        let startOfToday = Calendar.current.startOfDay(for: Date())
        return tasks
            .filter(shouldIncludeInList)
            .filter {
                guard let d = $0.scheduledDate else { return false }
                return d < startOfToday
            }
            .sorted { ($0.scheduledDate ?? .distantPast) < ($1.scheduledDate ?? .distantPast) }
    }

    public static func dueToday(in tasks: [Task]) -> [Task] {
        tasks
            .filter(shouldIncludeInList)
            .filter {
                guard let d = $0.scheduledDate else { return false }
                return Calendar.current.isDateInToday(d)
            }
            .sorted { $0.createdAt < $1.createdAt }
    }

    public static func upcoming(in tasks: [Task]) -> [Task] {
        let endOfToday = Calendar.current.startOfDay(for: Date()).addingTimeInterval(86_400)
        return tasks
            .filter(shouldIncludeInList)
            .filter {
                guard let d = $0.scheduledDate else { return false }
                return d >= endOfToday
            }
            .sorted { ($0.scheduledDate ?? .distantFuture) < ($1.scheduledDate ?? .distantFuture) }
    }

    public static func someday(in tasks: [Task]) -> [Task] {
        tasks
            .filter(shouldIncludeInList)
            .filter { $0.scheduledDate == nil }
            .sorted { $0.createdAt > $1.createdAt }
    }

    public static func todayCount(in tasks: [Task]) -> Int {
        overdue(in: tasks).count + dueToday(in: tasks).count
    }

    public static func upcomingCount(in tasks: [Task]) -> Int {
        upcoming(in: tasks).count
    }

    public static func somedayCount(in tasks: [Task]) -> Int {
        someday(in: tasks).count
    }

    public struct UpcomingGroup {
        public let title: String
        public let tasks: [Task]
        public init(title: String, tasks: [Task]) {
            self.title = title
            self.tasks = tasks
        }
    }

    public static func upcomingGroups(in tasks: [Task]) -> [UpcomingGroup] {
        let cal = Calendar.current
        let startOfToday = cal.startOfDay(for: Date())
        guard let startOfTomorrow = cal.date(byAdding: .day, value: 1, to: startOfToday),
              let startOfDayAfter = cal.date(byAdding: .day, value: 2, to: startOfToday),
              let endOfThisWeek = cal.date(byAdding: .day, value: 7, to: startOfToday) else {
            return []
        }

        let all = upcoming(in: tasks)
        var tomorrow: [Task] = []
        var thisWeek: [Task] = []
        var later: [Task] = []

        for task in all {
            guard let d = task.scheduledDate else { continue }
            if d >= startOfTomorrow && d < startOfDayAfter {
                tomorrow.append(task)
            } else if d >= startOfDayAfter && d < endOfThisWeek {
                thisWeek.append(task)
            } else {
                later.append(task)
            }
        }

        var out: [UpcomingGroup] = []
        if !tomorrow.isEmpty { out.append(UpcomingGroup(title: "TOMORROW", tasks: tomorrow)) }
        if !thisWeek.isEmpty { out.append(UpcomingGroup(title: "THIS WEEK", tasks: thisWeek)) }
        if !later.isEmpty { out.append(UpcomingGroup(title: "LATER", tasks: later)) }
        return out
    }
}
