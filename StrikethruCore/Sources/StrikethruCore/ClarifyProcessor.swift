import Foundation
import SwiftData

public enum ClarifyProcessor {
    @discardableResult
    public static func fileTask(
        from item: InboxItem,
        scheduledDate: Date,
        project: Project? = nil,
        in context: ModelContext
    ) throws -> Task {
        let task = Task(
            title: item.title.trimmingCharacters(in: .whitespacesAndNewlines),
            scheduledDate: Calendar.current.startOfDay(for: scheduledDate),
            project: project
        )
        context.insert(task)
        context.delete(item)
        try context.save()
        return task
    }

    @discardableResult
    public static func fileSomedayTask(
        from item: InboxItem,
        project: Project? = nil,
        in context: ModelContext
    ) throws -> Task {
        let task = Task(
            title: item.title.trimmingCharacters(in: .whitespacesAndNewlines),
            scheduledDate: nil,
            project: project
        )
        context.insert(task)
        context.delete(item)
        try context.save()
        return task
    }

    @discardableResult
    public static func fileProject(
        from item: InboxItem,
        firstActionTitle: String,
        firstActionDate: Date?,
        in context: ModelContext
    ) throws -> Project {
        let project = Project(title: item.title.trimmingCharacters(in: .whitespacesAndNewlines))
        let task = Task(
            title: firstActionTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            scheduledDate: firstActionDate.map { Calendar.current.startOfDay(for: $0) },
            project: project
        )
        context.insert(project)
        context.insert(task)
        context.delete(item)
        try context.save()
        return project
    }

    public static func trash(
        _ item: InboxItem,
        in context: ModelContext
    ) throws {
        context.delete(item)
        try context.save()
    }
}
