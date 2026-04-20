import Foundation
import SwiftData
import Testing
@testable import StrikethruCore

@Suite("StrikethruCore")
struct StrikethruCoreTests {
    @Test("InboxItem inserts and fetches by title")
    func insertAndFetchInboxItem() async throws {
        let container = StrikethruStore.makeContainer(inMemory: true)
        let context = ModelContext(container)

        let title = "Buy coffee beans"
        context.insert(InboxItem(title: title))
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<InboxItem>())
        #expect(fetched.count == 1)
        #expect(fetched.first?.title == title)
    }
}
