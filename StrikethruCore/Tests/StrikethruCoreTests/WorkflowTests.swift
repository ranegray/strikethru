import Foundation
import SwiftData
import Testing
@testable import StrikethruCore

@Suite("Clarify Workflows")
struct WorkflowTests {
    @Test("Inbox item clarifies into a scheduled task")
    func clarifyInboxItemIntoTask() throws {
        let container = StrikethruStore.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let item = InboxItem(title: "Buy coffee beans")
        context.insert(item)
        try context.save()

        let scheduled = Calendar.current.date(byAdding: .day, value: 1, to: Date())!
        _ = try ClarifyProcessor.fileTask(from: item, scheduledDate: scheduled, in: context)

        let tasks = try context.fetch(FetchDescriptor<Task>())
        let inbox = try context.fetch(FetchDescriptor<InboxItem>())
        #expect(tasks.count == 1)
        #expect(inbox.isEmpty)
        #expect(tasks.first?.scheduledDate != nil)
    }

    @Test("Inbox item clarifies into a new project and first action")
    func clarifyInboxItemIntoProject() throws {
        let container = StrikethruStore.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let item = InboxItem(title: "Plan summer launch")
        context.insert(item)
        try context.save()

        let project = try ClarifyProcessor.fileProject(
            from: item,
            firstActionTitle: "Draft launch brief",
            firstActionDate: nil,
            in: context
        )

        let projects = try context.fetch(FetchDescriptor<Project>())
        let tasks = try context.fetch(FetchDescriptor<Task>())
        let inbox = try context.fetch(FetchDescriptor<InboxItem>())
        #expect(projects.count == 1)
        #expect(tasks.count == 1)
        #expect(inbox.isEmpty)
        #expect(projects.first?.title == "Plan summer launch")
        #expect(tasks.first?.project?.id == project.id)
        #expect(tasks.first?.scheduledDate == nil)
    }

    @Test("Inbox item clarifies into a someday task")
    func clarifyInboxItemIntoSomedayTask() throws {
        let container = StrikethruStore.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let item = InboxItem(title: "Look into analog notebooks")
        context.insert(item)
        try context.save()

        _ = try ClarifyProcessor.fileSomedayTask(from: item, in: context)

        let tasks = try context.fetch(FetchDescriptor<Task>())
        let inbox = try context.fetch(FetchDescriptor<InboxItem>())
        #expect(tasks.count == 1)
        #expect(tasks.first?.scheduledDate == nil)
        #expect(inbox.isEmpty)
    }

    @Test("Inbox item can be trashed")
    func trashInboxItem() throws {
        let container = StrikethruStore.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let item = InboxItem(title: "Throw this away")
        context.insert(item)
        try context.save()

        try ClarifyProcessor.trash(item, in: context)

        let inbox = try context.fetch(FetchDescriptor<InboxItem>())
        #expect(inbox.isEmpty)
    }
}

@Suite("Project Review")
struct ProjectReviewTests {
    @Test("Cadence due calculation respects 7 14 and 30 day intervals")
    func cadenceDueCalculation() {
        let calendar = Calendar(identifier: .gregorian)
        let base = calendar.date(from: DateComponents(year: 2026, month: 4, day: 1))!

        let weekly = Project(title: "Weekly", reviewCadence: .weekly, lastReviewedAt: base)
        let biweekly = Project(title: "Biweekly", reviewCadence: .biweekly, lastReviewedAt: base)
        let monthly = Project(title: "Monthly", reviewCadence: .monthly, lastReviewedAt: base)

        let afterSix = calendar.date(byAdding: .day, value: 6, to: base)!
        let afterSeven = calendar.date(byAdding: .day, value: 7, to: base)!
        let afterThirteen = calendar.date(byAdding: .day, value: 13, to: base)!
        let afterFourteen = calendar.date(byAdding: .day, value: 14, to: base)!
        let afterTwentyNine = calendar.date(byAdding: .day, value: 29, to: base)!
        let afterThirty = calendar.date(byAdding: .day, value: 30, to: base)!

        #expect(weekly.isReviewDue(on: afterSix, calendar: calendar) == false)
        #expect(weekly.isReviewDue(on: afterSeven, calendar: calendar))
        #expect(biweekly.isReviewDue(on: afterThirteen, calendar: calendar) == false)
        #expect(biweekly.isReviewDue(on: afterFourteen, calendar: calendar))
        #expect(monthly.isReviewDue(on: afterTwentyNine, calendar: calendar) == false)
        #expect(monthly.isReviewDue(on: afterThirty, calendar: calendar))
    }

    @Test("Active project warning state is based on next actions")
    func activeProjectWarningState() {
        let project = Project(title: "Renew passport")
        #expect(project.hasActiveNextAction == false)

        let task = Task(title: "Fill out renewal form", project: project)
        project.tasks = [task]
        #expect(project.hasActiveNextAction)
    }

    @Test("Completing a project marks remaining tasks done")
    func completingProjectMarksTasksDone() {
        let project = Project(title: "File taxes")
        let activeTask = Task(title: "Collect receipts", status: .active, project: project)
        let doneTask = Task(title: "Download forms", status: .done, project: project)
        project.tasks = [activeTask, doneTask]

        project.applyReviewDecision(.complete, at: Date(timeIntervalSince1970: 100))

        #expect(project.status == .completed)
        #expect(project.lastReviewedAt == Date(timeIntervalSince1970: 100))
        #expect(activeTask.status == .done)
        #expect(doneTask.status == .done)
    }

    @Test("Task buckets exclude tasks under someday and completed projects")
    func taskBucketsExcludeHiddenProjects() {
        let today = Calendar.current.startOfDay(for: Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!

        let activeProject = Project(title: "Active", status: .active)
        let somedayProject = Project(title: "Someday", status: .somedayMaybe)
        let completedProject = Project(title: "Done", status: .completed)

        let visibleToday = Task(title: "Visible today", scheduledDate: today, project: activeProject)
        let hiddenToday = Task(title: "Hidden today", scheduledDate: today, project: somedayProject)
        let visibleUpcoming = Task(title: "Visible upcoming", scheduledDate: tomorrow, project: nil)
        let hiddenUpcoming = Task(title: "Hidden upcoming", scheduledDate: tomorrow, project: completedProject)
        let visibleSomeday = Task(title: "Visible someday", scheduledDate: nil, project: nil)
        let hiddenSomeday = Task(title: "Hidden someday", scheduledDate: nil, project: somedayProject)

        let tasks = [visibleToday, hiddenToday, visibleUpcoming, hiddenUpcoming, visibleSomeday, hiddenSomeday]

        #expect(TaskBuckets.todayCount(in: tasks) == 1)
        #expect(TaskBuckets.upcomingCount(in: tasks) == 1)
        #expect(TaskBuckets.somedayCount(in: tasks) == 1)
    }
}
