//
//  InputParser.swift
//  StrikethruCore
//
//  Pure parser: take a capture string and split it into title + optional
//  natural-language date hint + optional #project tag. Hints land in
//  InboxItem.notes as simple lines so Clarify can surface them later.
//

import Foundation

public struct ParsedCapture: Sendable, Equatable {
    public var title: String
    public var dueDate: Date?
    public var dueDateHint: String?
    public var projectHint: String?

    public init(
        title: String,
        dueDate: Date? = nil,
        dueDateHint: String? = nil,
        projectHint: String? = nil
    ) {
        self.title = title
        self.dueDate = dueDate
        self.dueDateHint = dueDateHint
        self.projectHint = projectHint
    }

    public var hasHints: Bool {
        dueDateHint != nil || projectHint != nil
    }
}

public enum InputParser {
    /// Parse a raw capture string into its structured form.
    public static func parse(_ input: String, now: Date = Date(), calendar: Calendar = .current) -> ParsedCapture {
        var working = input

        // Extract the first #project token.
        var projectHint: String?
        if let match = findTaggedToken(prefix: "#", in: working) {
            projectHint = match.token
            working.removeSubrange(match.range)
        }

        // Date detection via NSDataDetector (handles "tomorrow", "next fri", "in 3 days", ...)
        var dueDate: Date?
        var dueDateHint: String?
        if let (date, hint, range) = detectDate(in: working, now: now, calendar: calendar) {
            dueDate = date
            dueDateHint = hint
            working.removeSubrange(range)
        }

        let title = collapseWhitespace(working).trimmingCharacters(in: .whitespacesAndNewlines)

        return ParsedCapture(
            title: title,
            dueDate: dueDate,
            dueDateHint: dueDateHint,
            projectHint: projectHint
        )
    }

    /// Render the parsed hints as the `notes` string on an `InboxItem`. Returns nil if there's nothing to store.
    public static func notesString(from capture: ParsedCapture) -> String? {
        var lines: [String] = []
        if let hint = capture.dueDateHint {
            lines.append("when: \(hint)")
        }
        if let project = capture.projectHint {
            lines.append("#\(project)")
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    // MARK: - Internal

    private struct TaggedMatch {
        let token: String
        let range: Range<String.Index>
    }

    private static func findTaggedToken(prefix: Character, in source: String) -> TaggedMatch? {
        guard let start = source.firstIndex(of: prefix) else { return nil }
        // Must be at string start or preceded by whitespace to count as a token.
        if start != source.startIndex {
            let previous = source.index(before: start)
            if !source[previous].isWhitespace { return nil }
        }
        // Collect the token body: alphanumerics, underscores, hyphens.
        var cursor = source.index(after: start)
        while cursor < source.endIndex {
            let ch = source[cursor]
            if ch.isLetter || ch.isNumber || ch == "_" || ch == "-" {
                cursor = source.index(after: cursor)
            } else {
                break
            }
        }
        let body = source[source.index(after: start)..<cursor]
        guard !body.isEmpty else { return nil }

        // Swallow the leading whitespace so the surrounding title collapses cleanly.
        var rangeStart = start
        if rangeStart != source.startIndex {
            let previous = source.index(before: rangeStart)
            if source[previous].isWhitespace {
                rangeStart = previous
            }
        }
        return TaggedMatch(token: String(body), range: rangeStart..<cursor)
    }

    private static func detectDate(in source: String, now: Date, calendar: Calendar) -> (Date, String, Range<String.Index>)? {
        guard !source.isEmpty,
              let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue) else {
            return nil
        }
        let ns = source as NSString
        let fullRange = NSRange(location: 0, length: ns.length)
        guard let match = detector.firstMatch(in: source, range: fullRange),
              let date = match.date,
              let range = Range(match.range, in: source) else {
            return nil
        }
        let hint = String(source[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !hint.isEmpty else { return nil }

        // Expand the range to swallow a leading space so the title reads naturally after removal.
        var expanded = range
        if expanded.lowerBound != source.startIndex {
            let previous = source.index(before: expanded.lowerBound)
            if source[previous].isWhitespace {
                expanded = previous..<expanded.upperBound
            }
        }
        return (date, hint, expanded)
    }

    private static func collapseWhitespace(_ source: String) -> String {
        var result = ""
        var lastWasSpace = false
        for ch in source {
            if ch.isWhitespace {
                if !lastWasSpace { result.append(" ") }
                lastWasSpace = true
            } else {
                result.append(ch)
                lastWasSpace = false
            }
        }
        return result
    }
}
