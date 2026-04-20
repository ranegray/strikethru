//
//  WeeklyReviewView.swift
//  strikethru
//

import SwiftUI
import SwiftData
import StrikethruCore

struct WeeklyReviewView: View {
    @Bindable var store: WeeklyReviewStore

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \InboxItem.createdAt, order: .forward) private var inbox: [InboxItem]
    @Query(sort: \Project.title) private var projects: [Project]
    @Query private var tasks: [StrikethruCore.Task]

    @State private var expandedTaskID: UUID?
    @State private var editingProject: Project?

    private var dueProjects: [Project] {
        projects
            .filter { $0.status != .completed }
            .filter { $0.isReviewDue() }
            .sorted { lhs, rhs in
                switch (lhs.lastReviewedAt, rhs.lastReviewedAt) {
                case let (left?, right?):
                    if left != right { return left < right }
                case (nil, .some):
                    return true
                case (.some, nil):
                    return false
                case (nil, nil):
                    break
                }
                return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            }
    }

    private var pendingProjects: [Project] {
        dueProjects.filter { store.isProjectReviewed($0.id) == false }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header

                if store.isCompletedThisWeek {
                    completionCard
                } else if !store.isInProgress {
                    introCard
                } else {
                    stageContent
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 36)
            .padding(.bottom, 120)
        }
        .background(Color.stPaper)
        .sheet(item: $editingProject) { project in
            ProjectEditorSheet(project: project)
        }
        .onAppear {
            store.reload()
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            MonoLabel(text: "WEEKLY REVIEW", color: .stInkSoft, size: 10)
            Rectangle()
                .fill(Color.stLineStrong)
                .frame(height: 0.5)
            HStack(spacing: 10) {
                MonoLabel(text: store.cardTitle, color: .stInkSoft, size: 10)
                Text("·").foregroundStyle(Color.stInkFaint)
                MonoLabel(text: "DUE \(dayLabel(store.dueDate).uppercased())", color: .stInkFaint, size: 10)
            }
        }
    }

    @ViewBuilder
    private var stageContent: some View {
        switch store.currentStage ?? .clarifyInbox {
        case .clarifyInbox:
            stageShell(
                label: WeeklyReviewStage.clarifyInbox.label,
                title: WeeklyReviewStage.clarifyInbox.title,
                sub: "Clear the inbox first so the review works with real commitments, not loose capture.",
                progress: (1, 3)
            ) {
                ClarifyQueueView(mode: .reviewStage)

                HStack {
                    Spacer()
                    Button("Continue to Lists") {
                        store.setStage(.reviewLists)
                    }
                    .buttonStyle(.plain)
                    .font(STFont.mono(10, weight: .medium))
                    .tracking(1.0)
                    .foregroundStyle(Color.stPaper)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.stInk)
                    )
                    .disabled(!inbox.isEmpty)
                    .keyboardShortcut(.defaultAction)
                }
            }

        case .reviewLists:
            stageShell(
                label: WeeklyReviewStage.reviewLists.label,
                title: WeeklyReviewStage.reviewLists.title,
                sub: "Walk the current lists with the same inline controls you already use day to day.",
                progress: (2, 3)
            ) {
                reviewTaskLists

                HStack {
                    Spacer()
                    Button("Continue to Projects") {
                        store.setStage(.reviewProjects)
                    }
                    .buttonStyle(.plain)
                    .font(STFont.mono(10, weight: .medium))
                    .tracking(1.0)
                    .foregroundStyle(Color.stPaper)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.stInk)
                    )
                    .keyboardShortcut(.defaultAction)
                }
            }

        case .reviewProjects:
            stageShell(
                label: WeeklyReviewStage.reviewProjects.label,
                title: WeeklyReviewStage.reviewProjects.title,
                sub: "Review only the projects that are due. Make a verdict and move on.",
                progress: (3, 3)
            ) {
                if let project = pendingProjects.first {
                    projectReviewCard(project)
                } else {
                    finishingCard
                        .onAppear {
                            store.finishCurrentWeek()
                        }
                }
            }
        }
    }

    private var introCard: some View {
        VStack(alignment: .leading, spacing: 36) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    MonoLabel(text: "THIS WEEK", color: .stInkSoft, size: 10)
                    Rectangle()
                        .fill(Color.stLineStrong)
                        .frame(height: 1)
                }

                Text("A review worth doing.")
                    .font(STFont.serifTitle(56))
                    .foregroundStyle(Color.stInk)

                Text("Three stages. One pass. Resume where you left off if the week gets away from you.")
                    .font(STFont.italic(17))
                    .foregroundStyle(Color.stInkSoft)
                    .frame(maxWidth: 620, alignment: .leading)
            }

            VStack(alignment: .leading, spacing: 4) {
                introRow(index: 1, title: "Clarify Inbox", detail: "\(inbox.count) captured items waiting")
                introRow(index: 2, title: "Review Lists", detail: "\(TaskBuckets.todayCount(in: tasks)) today · \(TaskBuckets.upcomingCount(in: tasks)) upcoming · \(TaskBuckets.somedayCount(in: tasks)) someday")
                introRow(index: 3, title: "Review Projects", detail: "\(dueProjects.count) due projects")
            }

            HStack(spacing: 14) {
                Button(action: { store.beginReviewIfNeeded() }) {
                    HStack(spacing: 10) {
                        Text("Start review")
                            .font(STFont.body(14, weight: .medium))
                        Text("↩")
                            .font(STFont.mono(12))
                            .foregroundStyle(Color.stPaper.opacity(0.7))
                    }
                    .foregroundStyle(Color.stPaper)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.stInk)
                    )
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)

                Text("or press ↩ to begin")
                    .font(STFont.italic(13))
                    .foregroundStyle(Color.stInkFaint)
            }
        }
    }

    private func introRow(index: Int, title: String, detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 18) {
            Text(String(format: "%02d", index))
                .font(STFont.mono(11))
                .foregroundStyle(Color.stInkFaint)
                .frame(width: 24, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(STFont.body(16))
                    .foregroundStyle(Color.stInk)
                Text(detail)
                    .font(STFont.italic(13))
                    .foregroundStyle(Color.stInkSoft)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .overlay(
            Rectangle()
                .fill(Color.stLineStrong.opacity(0.6))
                .frame(height: 0.5),
            alignment: .bottom
        )
    }

    private var completionCard: some View {
        VStack(alignment: .leading, spacing: 40) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    MonoLabel(text: "DONE THIS WEEK", color: .stAccent, size: 10)
                    Rectangle()
                        .fill(Color.stLineStrong)
                        .frame(height: 1)
                }

                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.stAccent)
                        .frame(height: 4)
                        .frame(maxWidth: 220)
                        .offset(y: 24)
                    Text("Review complete.")
                        .font(STFont.serifTitle(64))
                        .foregroundStyle(Color.stInk)
                }

                Text("You only need one completed run per week. Come back Monday when the next week opens.")
                    .font(STFont.italic(17))
                    .foregroundStyle(Color.stInkSoft)
                    .frame(maxWidth: 620, alignment: .leading)
                    .padding(.top, 8)
            }

            HStack(alignment: .top, spacing: 64) {
                bigMetric(
                    label: "STREAK",
                    value: "\(store.streakCount)",
                    unit: store.streakCount == 1 ? "week" : "weeks",
                    accent: true
                )
                bigMetric(
                    label: "NEXT DUE",
                    value: dayLabel(nextWeekDueDate()),
                    unit: nil,
                    accent: false
                )
            }
        }
    }

    private func bigMetric(label: String, value: String, unit: String?, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            MonoLabel(text: label, color: .stInkSoft, size: 9)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(value)
                    .font(STFont.serifTitle(72))
                    .foregroundStyle(accent ? Color.stAccent : Color.stInk)
                if let unit {
                    Text(unit)
                        .font(STFont.italic(18))
                        .foregroundStyle(Color.stInkSoft)
                }
            }
        }
    }

    private var finishingCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            MonoLabel(text: "FINISHING", color: .stInkSoft, size: 10)
            Text("No due projects left.")
                .font(STFont.serifTitle(30))
                .foregroundStyle(Color.stInk)
            Text("Wrapping up the run and updating your streak.")
                .font(STFont.italic(14))
                .foregroundStyle(Color.stInkSoft)
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.stPaper)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.stLineStrong, lineWidth: 0.8)
        )
    }

    private var reviewTaskLists: some View {
        VStack(alignment: .leading, spacing: 0) {
            let overdue = TaskBuckets.overdue(in: tasks)
            let today = TaskBuckets.dueToday(in: tasks)
            let upcomingGroups = TaskBuckets.upcomingGroups(in: tasks)
            let someday = TaskBuckets.someday(in: tasks)

            if overdue.isEmpty && today.isEmpty && upcomingGroups.isEmpty && someday.isEmpty {
                Text("The lists are calm. Move on to the projects.")
                    .font(STFont.italic(14))
                    .foregroundStyle(Color.stInkSoft)
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
            }

            if !overdue.isEmpty {
                GroupHeader(text: "TODAY · OVERDUE")
                ForEach(overdue) { task in
                    TaskRowView(task: task, expandedID: $expandedTaskID)
                }
            }

            if !today.isEmpty {
                GroupHeader(text: "TODAY")
                ForEach(today) { task in
                    TaskRowView(task: task, expandedID: $expandedTaskID)
                }
            }

            ForEach(upcomingGroups, id: \.title) { group in
                GroupHeader(text: "UPCOMING · \(group.title)")
                ForEach(group.tasks) { task in
                    TaskRowView(task: task, expandedID: $expandedTaskID)
                }
            }

            if !someday.isEmpty {
                GroupHeader(text: "SOMEDAY")
                ForEach(someday) { task in
                    TaskRowView(task: task, expandedID: $expandedTaskID)
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.stPaper)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.stLineStrong, lineWidth: 0.8)
        )
    }

    private func projectReviewCard(_ project: Project) -> some View {
        let reviewedCount = dueProjects.count - pendingProjects.count + 1

        return VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    MonoLabel(text: "\(reviewedCount) OF \(dueProjects.count)", color: .stInkSoft, size: 10)
                    Text(project.title)
                        .font(STFont.serifTitle(34))
                        .foregroundStyle(Color.stInk)

                    if let notes = project.notes, !notes.isEmpty {
                        Text(notes)
                            .font(STFont.italic(14))
                            .foregroundStyle(Color.stInkSoft)
                    }
                }

                Spacer()

                Button("Edit Project") {
                    editingProject = project
                }
                .buttonStyle(.plain)
                .font(STFont.mono(10))
                .foregroundStyle(Color.stInkSoft)
            }

            HStack(spacing: 24) {
                metric("STATUS", projectStatusLabel(project.status))
                metric("REVIEW", project.reviewCadence.label)
                metric("LAST", project.lastReviewedAt.map(dayLabel) ?? "Never")
                metric("ACTIVE TASKS", "\(project.activeTasks.count)")
            }

            if project.status == .active && !project.hasActiveNextAction {
                Text("This project is active but has no next action.")
                    .font(STFont.body(13))
                    .foregroundStyle(Color.stAccent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.stHighlight.opacity(0.45))
                    )
            }

            if let nextReview = project.nextReviewDueDate() {
                Text("Next review due \(dayLabel(nextReview)).")
                    .font(STFont.italic(14))
                    .foregroundStyle(Color.stInkSoft)
            }

            HStack(spacing: 10) {
                verdictButton("1", "Keep Active") {
                    apply(.keepActive, to: project)
                }
                .keyboardShortcut("1", modifiers: [])

                verdictButton("2", "Move to Someday") {
                    apply(.moveToSomeday, to: project)
                }
                .keyboardShortcut("2", modifiers: [])

                verdictButton("3", "Complete") {
                    apply(.complete, to: project)
                }
                .keyboardShortcut("3", modifiers: [])
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.stPaper)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.stLineStrong, lineWidth: 0.8)
        )
    }

    private func apply(_ decision: ProjectReviewDecision, to project: Project) {
        project.applyReviewDecision(decision)
        try? modelContext.save()
        store.markProjectReviewed(project.id)
    }

    private func stageShell<Content: View>(
        label: String,
        title: String,
        sub: String,
        progress: (current: Int, total: Int)? = nil,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .center, spacing: 14) {
                MonoLabel(text: label, color: .stInkSoft, size: 10)
                if let progress {
                    stageProgressSegments(current: progress.current, total: progress.total)
                }
                Rectangle()
                    .fill(Color.stLineStrong)
                    .frame(height: 1)
            }

            Text(title)
                .font(STFont.serifTitle(38))
                .foregroundStyle(Color.stInk)

            Text(sub)
                .font(STFont.italic(15))
                .foregroundStyle(Color.stInkSoft)
                .frame(maxWidth: 640, alignment: .leading)

            content()
        }
    }

    private func stageProgressSegments(current: Int, total: Int) -> some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { i in
                Rectangle()
                    .fill(i < current ? Color.stInk : Color.stLineStrong)
                    .frame(width: 22, height: 2)
            }
        }
    }

    private func previewRow(_ number: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 12) {
            Text(number)
                .font(STFont.mono(10))
                .foregroundStyle(Color.stInkSoft)
                .frame(width: 18, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(STFont.body(14))
                    .foregroundStyle(Color.stInk)
                Text(detail)
                    .font(STFont.body(12))
                    .foregroundStyle(Color.stInkSoft)
            }
        }
        .padding(.vertical, 4)
    }

    private func verdictButton(_ shortcut: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(shortcut)
                    .font(STFont.mono(10))
                Text(title)
                    .font(STFont.body(13))
            }
            .foregroundStyle(Color.stInk)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.stLineStrong, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            MonoLabel(text: label, color: .stInkSoft, size: 9)
            Text(value)
                .font(STFont.body(13))
                .foregroundStyle(Color.stInk)
        }
    }

    private func dayLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }

    private func nextWeekDueDate() -> Date {
        let nextWeek = Calendar.current.date(byAdding: .day, value: 7, to: store.dueDate) ?? store.dueDate
        return ReviewCalendar.endOfReviewWeek(for: nextWeek, calendar: .current)
    }

    private func projectStatusLabel(_ status: ProjectStatus) -> String {
        switch status {
        case .active: "Active"
        case .somedayMaybe: "Someday"
        case .completed: "Completed"
        }
    }
}
