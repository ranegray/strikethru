import Foundation

public enum TaskStatus: String, Codable, CaseIterable, Sendable {
    case active
    case done
}

public enum ProjectStatus: String, Codable, CaseIterable, Sendable {
    case active
    case somedayMaybe
    case completed
}

public enum ReviewCadence: String, Codable, CaseIterable, Sendable {
    case weekly
    case biweekly
    case monthly

    public var dayInterval: Int {
        switch self {
        case .weekly: 7
        case .biweekly: 14
        case .monthly: 30
        }
    }

    public var label: String {
        switch self {
        case .weekly: "Weekly"
        case .biweekly: "Biweekly"
        case .monthly: "Monthly"
        }
    }
}
