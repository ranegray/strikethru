import Foundation
import SwiftData

@Model
public final class Area {
    public var id: UUID = UUID()
    public var title: String = ""

    @Relationship(deleteRule: .nullify, inverse: \Project.area)
    public var projects: [Project]?

    public init(
        id: UUID = UUID(),
        title: String = "",
        projects: [Project]? = nil
    ) {
        self.id = id
        self.title = title
        self.projects = projects
    }
}
