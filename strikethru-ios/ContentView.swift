//
//  ContentView.swift
//  strikethru-ios
//

import SwiftUI
import SwiftData
import CoreData
import Combine
import StrikethruCore

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var refreshID = UUID()

    var body: some View {
        NavigationStack {
            RootListScreen()
                .id(refreshID)
                .onAppear {
                    SampleData.seedIfNeeded(modelContext)
                }
        }
        .tint(Color.stInk)
        .preferredColorScheme(.light)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                refreshID = UUID()
            }
        }
        .onReceive(
            NotificationCenter.default
                .publisher(for: .NSPersistentStoreRemoteChange)
                .debounce(for: .milliseconds(400), scheduler: DispatchQueue.main)
        ) { _ in
            refreshID = UUID()
        }
    }
}

private struct RootListScreen: View {
    @Query(sort: \InboxItem.createdAt, order: .reverse) private var inbox: [InboxItem]
    @Query(sort: \Project.title) private var projects: [Project]
    @Query private var tasks: [StrikethruCore.Task]
    @Environment(\.modelContext) private var modelContext

    @State private var showingNewProject: Bool = false
    @State private var newProjectName: String = ""

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 18)

                    sectionLabel("LISTS")
                    navRow(title: "Inbox", count: inbox.count) { InboxScreen() }
                    navRow(title: "Today", count: TaskBuckets.todayCount(in: tasks)) {
                        TaskListScreen(kind: .today)
                    }
                    navRow(title: "Upcoming", count: TaskBuckets.upcomingCount(in: tasks)) {
                        TaskListScreen(kind: .upcoming)
                    }
                    navRow(title: "Someday", count: TaskBuckets.somedayCount(in: tasks)) {
                        TaskListScreen(kind: .someday)
                    }

                    HStack {
                        MonoLabel(text: "PROJECTS", size: 10)
                        Spacer()
                        Button {
                            newProjectName = ""
                            showingNewProject = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.stInkSoft)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 22)
                    .padding(.bottom, 6)

                    if projects.isEmpty {
                        Text("No projects yet. Tap + to make one.")
                            .font(STFont.italic(13))
                            .foregroundStyle(Color.stInkSoft)
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                    } else {
                        ForEach(projects) { project in
                            navRow(
                                title: project.title,
                                count: project.tasks?.count ?? 0,
                                showCheckbox: true
                            ) {
                                ProjectScreen(projectID: project.id)
                            }
                        }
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
        .alert("New project", isPresented: $showingNewProject) {
            TextField("Name", text: $newProjectName)
            Button("Create") { createProject() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("What's this project for?")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            MonoLabel(text: "STRIKETHRU", size: 10)
            Text("Get it out of your head.")
                .font(STFont.italic(15))
                .foregroundStyle(Color.stInkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sectionLabel(_ text: String) -> some View {
        MonoLabel(text: text, size: 10)
            .padding(.horizontal, 20)
            .padding(.bottom, 6)
    }

    private func navRow<Destination: View>(
        title: String,
        count: Int,
        showCheckbox: Bool = false,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink(destination: destination()) {
            HStack(spacing: 10) {
                if showCheckbox {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .strokeBorder(Color.stInkFaint, lineWidth: 1)
                        .frame(width: 12, height: 12)
                }
                Text(title)
                    .font(STFont.body(17))
                    .foregroundStyle(Color.stInk)
                Spacer()
                Text("\(count)")
                    .font(STFont.mono(11))
                    .foregroundStyle(Color.stInkFaint)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.stInkFaint)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func createProject() {
        let trimmed = newProjectName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let project = Project(title: trimmed)
        modelContext.insert(project)
        try? modelContext.save()
    }
}

#Preview {
    ContentView()
        .modelContainer(StrikethruStore.makeContainer(inMemory: true))
}
