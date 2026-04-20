import Foundation
import SwiftData

@Model
public final class InboxItem {
    public var id: UUID = UUID()
    public var title: String = ""
    public var notes: String?
    public var createdAt: Date = Date()
    public var completedAt: Date?

    public init(
        id: UUID = UUID(),
        title: String = "",
        notes: String? = nil,
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
}
