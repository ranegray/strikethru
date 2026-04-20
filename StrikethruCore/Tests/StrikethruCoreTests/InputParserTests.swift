import Foundation
import Testing
@testable import StrikethruCore

@Suite("InputParser")
struct InputParserTests {
    @Test("Plain text is returned as the title")
    func plainText() {
        let result = InputParser.parse("buy milk")
        #expect(result.title == "buy milk")
        #expect(result.dueDateHint == nil)
        #expect(result.projectHint == nil)
        #expect(result.hasHints == false)
    }

    @Test("#project token is extracted and stripped")
    func projectTag() {
        let result = InputParser.parse("revisit onboarding doc #product")
        #expect(result.title == "revisit onboarding doc")
        #expect(result.projectHint == "product")
    }

    @Test("#project mid-sentence is lifted cleanly")
    func projectTagMidSentence() {
        let result = InputParser.parse("draft #q2 roadmap summary")
        #expect(result.title == "draft roadmap summary")
        #expect(result.projectHint == "q2")
    }

    @Test("'tomorrow' is recognized as a date hint")
    func dateHintTomorrow() {
        let result = InputParser.parse("pick up prescription tomorrow")
        #expect(result.title == "pick up prescription")
        #expect(result.dueDateHint?.lowercased() == "tomorrow")
        #expect(result.dueDate != nil)
    }

    @Test("Combined tokens: title + date + project")
    func dateAndProject() {
        let result = InputParser.parse("draft Q2 roadmap tomorrow #product")
        #expect(result.projectHint == "product")
        #expect(result.dueDateHint?.lowercased().contains("tomorrow") == true)
        #expect(result.title == "draft Q2 roadmap")
    }

    @Test("# without a word body is ignored")
    func emptyTokenIgnored() {
        let result = InputParser.parse("just # by itself")
        #expect(result.title == "just # by itself")
        #expect(result.projectHint == nil)
    }

    @Test("# touching another word is not treated as a tag")
    func hashNotAtBoundary() {
        let result = InputParser.parse("C#programming resources")
        #expect(result.projectHint == nil)
        #expect(result.title == "C#programming resources")
    }

    @Test("Notes string renders hints as newline-separated lines")
    func notesRendering() {
        let capture = ParsedCapture(
            title: "draft roadmap",
            dueDate: Date(),
            dueDateHint: "tomorrow",
            projectHint: "product"
        )
        let notes = InputParser.notesString(from: capture)
        #expect(notes?.contains("when: tomorrow") == true)
        #expect(notes?.contains("#product") == true)
    }

    @Test("Notes string is nil when no hints present")
    func notesEmpty() {
        let capture = ParsedCapture(title: "just text")
        #expect(InputParser.notesString(from: capture) == nil)
    }
}
