import Foundation

public enum DateChoice: String, CaseIterable, Hashable, Sendable {
    case none
    case today
    case tomorrow
    case nextWeek

    public var label: String {
        switch self {
        case .none: "NONE"
        case .today: "TODAY"
        case .tomorrow: "TOMORROW"
        case .nextWeek: "NEXT WEEK"
        }
    }

    public var resolvedDate: Date? {
        let cal = Calendar.current
        switch self {
        case .none: return nil
        case .today: return cal.startOfDay(for: Date())
        case .tomorrow: return cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: Date()))
        case .nextWeek: return cal.date(byAdding: .day, value: 7, to: cal.startOfDay(for: Date()))
        }
    }

    public static func from(date: Date?) -> DateChoice {
        guard let date else { return .none }
        let cal = Calendar.current
        if cal.isDateInToday(date) { return .today }
        if cal.isDateInTomorrow(date) { return .tomorrow }
        if let nextWeek = cal.date(byAdding: .day, value: 7, to: cal.startOfDay(for: Date())),
           cal.isDate(date, inSameDayAs: nextWeek) { return .nextWeek }
        return .none
    }
}
