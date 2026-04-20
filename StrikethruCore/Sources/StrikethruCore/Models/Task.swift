import Foundation
import SwiftData

@Model
public final class Task {
    public var id: UUID = UUID()
    public var title: String = ""
    public var notes: String?
    public var status: TaskStatus = TaskStatus.active
    public var dueDate: Date?
    public var scheduledDate: Date?
    public var project: Project?
    public var createdAt: Date = Date()

    public init(
        id: UUID = UUID(),
        title: String = "",
        notes: String? = nil,
        status: TaskStatus = .active,
        dueDate: Date? = nil,
        scheduledDate: Date? = nil,
        project: Project? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.status = status
        self.dueDate = dueDate
        self.scheduledDate = scheduledDate
        self.project = project
        self.createdAt = createdAt
    }
}
