//
//  ProjectView.swift
//  strikethru
//

import SwiftUI
import SwiftData
import StrikethruCore

struct ProjectView: View {
    let projectID: UUID
    @Query private var projects: [Project]
    @State private var expandedID: UUID?
    @State private var showingEditor: Bool = false

    init(projectID: UUID) {
        self.projectID = projectID
        let predicate = #Predicate<Project> { $0.id == projectID }
        _projects = Query(filter: predicate)
    }

    var body: some View {
        if let project = projects.first {
            content(project: project)
        } else {
            EmptyStateView(title: "Project not found")
        }
    }

    private func content(project: Project) -> some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header(project: project)

                    let allTasks = project.tasks ?? []
                    let active = allTasks.filter { $0.status == .active }
                    let completed = allTasks.filter { $0.status == .done }

                    if !active.isEmpty {
                        GroupHeader(text: "NEXT ACTIONS")
                        ForEach(active) { task in
                            TaskRowView(task: task, expandedID: $expandedID, showProject: false)
                        }
                    }

                    if !completed.isEmpty {
                        GroupHeader(text: "COMPLETED")
                        ForEach(completed) { task in
                            TaskRowView(task: task, expandedID: $expandedID, showProject: false)
                        }
                    }

                    Spacer().frame(height: 24)
                }
            }
            .background(Color.stPaper)

            Divider().background(Color.stLineStrong)

            metadataPanel(project: project)
                .frame(width: 220)
                .background(Color.stPaper)
        }
        .background(Color.stPaper)
        .sheet(isPresented: $showingEditor) {
            ProjectEditorSheet(project: project)
        }
    }

    private func header(project: Project) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                HStack(spacing: 6) {
                    MonoLabel(text: "PROJECT", color: .stInkSoft, size: 10)
                    Text("·").foregroundStyle(Color.stInkFaint)
                    MonoLabel(text: statusLabel(project.status), color: .stInkSoft, size: 10)
                }
                Spacer()
                Button("Edit Project") {
                    showingEditor = true
                }
                .buttonStyle(.plain)
                .font(STFont.mono(10))
                .foregroundStyle(Color.stInkSoft)
            }

            Text(project.title)
                .font(STFont.serifTitle(36))
                .foregroundStyle(Color.stInk)

            if let notes = project.notes, !notes.isEmpty {
                Text(notes)
                    .font(STFont.italic(14))
                    .foregroundStyle(Color.stInkSoft)
                    .frame(maxWidth: 520, alignment: .leading)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 40)
        .padding(.bottom, 16)
    }

    private func metadataPanel(project: Project) -> some View {
        let allTasks = project.tasks ?? []
        let active = allTasks.filter { $0.status == .active }.count
        let total = allTasks.count
        let completed = total - active
        let progress = total > 0 ? Double(completed) / Double(total) : 0

        return VStack(alignment: .leading, spacing: 18) {
            metaRow(label: "OUTCOME", value: project.title)
            metaRow(label: "REVIEW", value: project.reviewCadence.label)
            metaRow(label: "STATUS", value: projectStatusLabel(project.status))
            metaRow(label: "LAST", value: dateLabel(project.lastReviewedAt))
            metaRow(label: "NEXT", value: dateLabel(project.nextReviewDueDate()))

            VStack(alignment: .leading, spacing: 6) {
                MonoLabel(text: "PROGRESS", color: .stInkSoft, size: 10)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.stLineStrong)
                            .frame(height: 1)
                        Rectangle()
                            .fill(Color.stInk)
                            .frame(width: geo.size.width * progress, height: 1)
                    }
                }
                .frame(height: 1)
                Text("\(completed) of \(total) · \(Int(progress * 100))%")
                    .font(STFont.mono(10))
                    .foregroundStyle(Color.stInkSoft)
            }

            if project.status == .active && !project.hasActiveNextAction {
                Text("Missing next action.")
                    .font(STFont.body(12))
                    .foregroundStyle(Color.stAccent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.stHighlight.opacity(0.45))
                    )
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 64)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func metaRow(label: String, value: String) -> some View {
        HStack {
            MonoLabel(text: label, color: .stInkSoft, size: 10)
            Spacer()
            Text(value)
                .font(STFont.body(12))
                .foregroundStyle(Color.stInk)
        }
    }

    private func statusLabel(_ status: ProjectStatus) -> String {
        switch status {
        case .active: "ACTIVE"
        case .somedayMaybe: "SOMEDAY"
        case .completed: "COMPLETED"
        }
    }

    private func projectStatusLabel(_ status: ProjectStatus) -> String {
        switch status {
        case .active: "Active"
        case .somedayMaybe: "Someday"
        case .completed: "Completed"
        }
    }

    private func dateLabel(_ date: Date?) -> String {
        guard let date else { return "Never" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }
}

struct EmptyStateView: View {
    let title: String
    var body: some View {
        VStack {
            Spacer()
            Text(title)
                .font(STFont.serifTitle(28))
                .foregroundStyle(Color.stInkSoft)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.stPaper)
    }
}
