//
//  TaskListScreen.swift
//  strikethru-ios
//

import SwiftUI
import SwiftData
import StrikethruCore

struct TaskListScreen: View {
    let kind: Kind

    @Query private var tasks: [StrikethruCore.Task]
    @State private var expandedID: UUID?

    enum Kind: Hashable {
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
            case .today: "Scheduled for today and anything overdue."
            case .upcoming: "What's ahead, sorted by when."
            case .someday: "No date yet. Pull forward in the weekly."
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 12)

                    switch kind {
                    case .today: todayBody
                    case .upcoming: upcomingBody
                    case .someday: somedayBody
                    }

                    Spacer().frame(height: 120)
                }
            }
            .refreshable { await refreshDelay() }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.stPaper.ignoresSafeArea())

            iOSCaptureBar()
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
        }
        .background(Color.stPaper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            MonoLabel(text: "\(visibleCount) ACTIVE", size: 10)
            Text(kind.title)
                .font(STFont.serifTitle(42))
                .foregroundStyle(Color.stInk)
            Text(kind.subtitle)
                .font(STFont.italic(13))
                .foregroundStyle(Color.stInkSoft)
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var visibleCount: Int {
        switch kind {
        case .today: TaskBuckets.todayCount(in: tasks)
        case .upcoming: TaskBuckets.upcomingCount(in: tasks)
        case .someday: TaskBuckets.somedayCount(in: tasks)
        }
    }

    @ViewBuilder
    private var todayBody: some View {
        let overdue = TaskBuckets.overdue(in: tasks)
        let today = TaskBuckets.dueToday(in: tasks)

        if overdue.isEmpty && today.isEmpty {
            emptyState("Nothing scheduled for today.")
        }

        if !overdue.isEmpty {
            sectionLabel("OVERDUE")
            ForEach(overdue) { task in
                iOSTaskRow(task: task, expandedID: $expandedID)
            }
        }

        if !today.isEmpty {
            sectionLabel("TODAY")
            ForEach(today) { task in
                iOSTaskRow(task: task, expandedID: $expandedID)
            }
        }
    }

    @ViewBuilder
    private var upcomingBody: some View {
        let groups = TaskBuckets.upcomingGroups(in: tasks)

        if groups.isEmpty {
            emptyState("Nothing scheduled ahead.")
        }

        ForEach(groups, id: \.title) { group in
            sectionLabel(group.title)
            ForEach(group.tasks) { task in
                iOSTaskRow(task: task, expandedID: $expandedID)
            }
        }
    }

    @ViewBuilder
    private var somedayBody: some View {
        let items = TaskBuckets.someday(in: tasks)

        if items.isEmpty {
            emptyState("Nothing without a date.")
        } else {
            sectionLabel("NO DATE")
            ForEach(items) { task in
                iOSTaskRow(task: task, expandedID: $expandedID)
            }
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        MonoLabel(text: text, size: 10)
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 6)
    }

    private func emptyState(_ text: String) -> some View {
        Text(text)
            .font(STFont.italic(14))
            .foregroundStyle(Color.stInkSoft)
            .padding(.horizontal, 20)
            .padding(.top, 40)
    }
}
