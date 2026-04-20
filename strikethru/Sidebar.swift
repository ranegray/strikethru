//
//  Sidebar.swift
//  strikethru
//

import SwiftUI
import SwiftData
import StrikethruCore

enum SidebarSelection: Hashable {
    case inbox
    case today
    case upcoming
    case someday
    case clarify
    case weeklyReview
    case project(UUID)
}

struct SidebarView: View {
    @Binding var selection: SidebarSelection
    @Bindable var reviewStore: WeeklyReviewStore
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \InboxItem.createdAt, order: .reverse) private var inbox: [InboxItem]
    @Query(sort: \Project.title) private var projects: [Project]
    @Query private var tasks: [StrikethruCore.Task]
    @State private var showingNewProject: Bool = false
    @State private var newProjectName: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StrikethruLogo()
                .padding(.horizontal, 20)
                .padding(.top, 22)
                .padding(.bottom, 22)

            NavRow(title: "Inbox", count: inbox.count, selection: .inbox, binding: $selection)
            NavRow(title: "Today", count: TaskBuckets.todayCount(in: tasks), selection: .today, binding: $selection)
            NavRow(title: "Upcoming", count: TaskBuckets.upcomingCount(in: tasks), selection: .upcoming, binding: $selection)
            NavRow(title: "Someday", count: TaskBuckets.somedayCount(in: tasks), selection: .someday, binding: $selection)

            Spacer().frame(height: 22)
            HStack {
                MonoLabel(text: "PROJECTS", color: .stInkSoft, size: 9)
                Spacer()
                Button {
                    newProjectName = ""
                    showingNewProject = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.stInkSoft)
                }
                .buttonStyle(.plain)
                .help("New project")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 6)

            ForEach(sortedProjects) { project in
                NavRow(
                    title: project.title,
                    count: project.tasks?.count ?? 0,
                    selection: .project(project.id),
                    binding: $selection,
                    showCheckbox: true,
                    isMuted: project.status != .active
                )
            }

            Spacer()

            WeeklyReviewCard(store: reviewStore, isSelected: selection == .weeklyReview) {
                selection = .weeklyReview
            }
                .padding(.horizontal, 14)
                .padding(.bottom, 16)
        }
        .frame(minWidth: 230, idealWidth: 240, maxWidth: 260)
        .background(Color.stPaperDeep)
        .alert("New project", isPresented: $showingNewProject) {
            TextField("Name", text: $newProjectName)
            Button("Create") { createProject() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("What's this project for?")
        }
    }

    private func createProject() {
        let trimmed = newProjectName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let project = Project(title: trimmed)
        modelContext.insert(project)
        try? modelContext.save()
        selection = .project(project.id)
    }

    private var sortedProjects: [Project] {
        projects.sorted { lhs, rhs in
            let leftRank = projectRank(lhs.status)
            let rightRank = projectRank(rhs.status)
            if leftRank != rightRank {
                return leftRank < rightRank
            }
            return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
        }
    }

    private func projectRank(_ status: ProjectStatus) -> Int {
        switch status {
        case .active: 0
        case .somedayMaybe: 1
        case .completed: 2
        }
    }

    @ViewBuilder
    private func sectionHeader(_ text: String) -> some View {
        MonoLabel(text: text, color: .stInkSoft, size: 9)
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
    }
}

private struct NavRow: View {
    let title: String
    let count: Int
    let selection: SidebarSelection
    @Binding var binding: SidebarSelection
    var showCheckbox: Bool = false
    var isMuted: Bool = false

    private var isSelected: Bool { binding == selection }

    var body: some View {
        Button {
            binding = selection
        } label: {
            HStack(spacing: 8) {
                if showCheckbox {
                    SidebarCheckbox()
                }
                Text(title)
                    .font(STFont.body(13))
                    .foregroundStyle(isMuted ? Color.stInkSoft : Color.stInk)
                Spacer()
                Text("\(count)")
                    .font(STFont.mono(10))
                    .foregroundStyle(isMuted ? Color.stInkSoft : Color.stInkFaint)
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(isSelected ? Color.stAccent : .clear)
                    .frame(width: 2)
            }
        }
        .buttonStyle(.plain)
    }
}
