import Foundation
import SwiftData

@Model
public final class Project {
    public var id: UUID = UUID()
    public var title: String = ""
    public var notes: String?
    public var status: ProjectStatus = ProjectStatus.active
    public var reviewCadence: ReviewCadence = ReviewCadence.weekly
    public var lastReviewedAt: Date?
    public var area: Area?

    @Relationship(deleteRule: .nullify, inverse: \Task.project)
    public var tasks: [Task]?

    public init(
        id: UUID = UUID(),
        title: String = "",
        notes: String? = nil,
        status: ProjectStatus = .active,
        reviewCadence: ReviewCadence = .weekly,
        lastReviewedAt: Date? = nil,
        area: Area? = nil,
        tasks: [Task]? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.status = status
        self.reviewCadence = reviewCadence
        self.lastReviewedAt = lastReviewedAt
        self.area = area
        self.tasks = tasks
    }
}
