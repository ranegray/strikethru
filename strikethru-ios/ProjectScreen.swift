//
//  ProjectScreen.swift
//  strikethru-ios
//

import SwiftUI
import SwiftData
import StrikethruCore

struct ProjectScreen: View {
    let projectID: UUID
    @Query private var projects: [Project]
    @State private var expandedID: UUID?

    init(projectID: UUID) {
        self.projectID = projectID
        let predicate = #Predicate<Project> { $0.id == projectID }
        _projects = Query(filter: predicate)
    }

    var body: some View {
        if let project = projects.first {
            content(project: project)
        } else {
            VStack {
                Spacer()
                Text("Project not found")
                    .font(STFont.serifTitle(22))
                    .foregroundStyle(Color.stInkSoft)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.stPaper.ignoresSafeArea())
        }
    }

    private func content(project: Project) -> some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header(project: project)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 12)

                    let allTasks = project.tasks ?? []
                    let active = allTasks.filter { $0.status == .active }
                    let completed = allTasks.filter { $0.status == .done }

                    if !active.isEmpty {
                        sectionLabel("NEXT ACTIONS")
                        ForEach(active) { task in
                            iOSTaskRow(task: task, expandedID: $expandedID, showProject: false)
                        }
                    }

                    if !completed.isEmpty {
                        sectionLabel("COMPLETED")
                        ForEach(completed) { task in
                            iOSTaskRow(task: task, expandedID: $expandedID, showProject: false)
                        }
                    }

                    if allTasks.isEmpty {
                        Text("No tasks filed yet. Process an inbox item into this project.")
                            .font(STFont.italic(14))
                            .foregroundStyle(Color.stInkSoft)
                            .padding(.horizontal, 20)
                            .padding(.top, 40)
                    }

                    Spacer().frame(height: 120)
                }
            }
            .refreshable { await refreshDelay() }
            .background(Color.stPaper.ignoresSafeArea())

            iOSCaptureBar()
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
        }
        .background(Color.stPaper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    private func header(project: Project) -> some View {
        let allTasks = project.tasks ?? []
        let completedCount = allTasks.filter { $0.status == .done }.count
        let total = allTasks.count

        return VStack(alignment: .leading, spacing: 6) {
            MonoLabel(text: "PROJECT · \(completedCount)/\(total)", size: 10)
            Text(project.title)
                .font(STFont.serifTitle(38))
                .foregroundStyle(Color.stInk)

            if let notes = project.notes, !notes.isEmpty {
                Text(notes)
                    .font(STFont.italic(13))
                    .foregroundStyle(Color.stInkSoft)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sectionLabel(_ text: String) -> some View {
        MonoLabel(text: text, size: 10)
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 6)
    }
}
