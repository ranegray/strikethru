//
//  TaskListView.swift
//  strikethru
//

import SwiftUI
import SwiftData
import StrikethruCore

struct TaskListView: View {
    let kind: Kind

    @Query private var tasks: [StrikethruCore.Task]
    @State private var expandedID: UUID?

    enum Kind {
        case today, upcoming, someday

        var title: String {
            switch self {
            case .today: "Today"
            case .upcoming: "Upcoming"
            case .someday: "Someday"
            }
        }

        var subtitle: String {
            switch self {
            case .today: "Scheduled for today and anything overdue. Work through it."
            case .upcoming: "What's ahead, sorted by when you've scheduled it."
            case .someday: "No date yet. Review in the weekly and pull forward what's ready."
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                switch kind {
                case .today: todayBody
                case .upcoming: upcomingBody
                case .someday: somedayBody
                }

                Spacer().frame(height: 72)
            }
        }
        .background(Color.stPaper)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(kind.title)
                    .font(STFont.serifTitle(38))
                    .foregroundStyle(Color.stInk)
                Spacer()
                MonoLabel(text: "\(visibleCount) ACTIVE", color: .stInkSoft, size: 10)
            }

            Text(kind.subtitle)
                .font(STFont.italic(14))
                .foregroundStyle(Color.stInkSoft)
                .frame(maxWidth: 600, alignment: .leading)
        }
        .padding(.horizontal, 24)
        .padding(.top, 40)
        .padding(.bottom, 16)
    }

    // MARK: - Today

    @ViewBuilder
    private var todayBody: some View {
        let overdue = TaskBuckets.overdue(in: tasks)
        let today = TaskBuckets.dueToday(in: tasks)

        if overdue.isEmpty && today.isEmpty {
            emptyState(text: "Nothing scheduled for today.")
        }

        if !overdue.isEmpty {
            GroupHeader(text: "OVERDUE")
            ForEach(overdue) { task in
                TaskRowView(task: task, expandedID: $expandedID)
            }
        }

        if !today.isEmpty {
            GroupHeader(text: "TODAY")
            ForEach(today) { task in
                TaskRowView(task: task, expandedID: $expandedID)
            }
        }
    }

    // MARK: - Upcoming

    @ViewBuilder
    private var upcomingBody: some View {
        let groups = TaskBuckets.upcomingGroups(in: tasks)

        if groups.isEmpty {
            emptyState(text: "Nothing scheduled ahead. Process the inbox to plan your week.")
        }

        ForEach(groups, id: \.title) { group in
            GroupHeader(text: group.title)
            ForEach(group.tasks) { task in
                TaskRowView(task: task, expandedID: $expandedID)
            }
        }
    }

    // MARK: - Someday

    @ViewBuilder
    private var somedayBody: some View {
        let someday = TaskBuckets.someday(in: tasks)

        if someday.isEmpty {
            emptyState(text: "Nothing without a date. Everything active has a when.")
        } else {
            GroupHeader(text: "NO DATE")
            ForEach(someday) { task in
                TaskRowView(task: task, expandedID: $expandedID)
            }
        }
    }

    private var visibleCount: Int {
        switch kind {
        case .today:
            return TaskBuckets.overdue(in: tasks).count + TaskBuckets.dueToday(in: tasks).count
        case .upcoming:
            return TaskBuckets.upcoming(in: tasks).count
        case .someday:
            return TaskBuckets.someday(in: tasks).count
        }
    }

    private func emptyState(text: String) -> some View {
        Text(text)
            .font(STFont.italic(14))
            .foregroundStyle(Color.stInkSoft)
            .padding(.horizontal, 24)
            .padding(.top, 40)
    }
}

