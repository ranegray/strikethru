//
//  ContentView.swift
//  strikethru
//

import SwiftUI
import SwiftData
import CoreData
import Combine
import StrikethruCore

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var selection: SidebarSelection = .inbox
    @State private var refreshID = UUID()
    @State private var weeklyReviewStore = WeeklyReviewStore()

    var body: some View {
        HStack(spacing: 0) {
            SidebarView(selection: $selection, reviewStore: weeklyReviewStore)

            Rectangle()
                .fill(Color.stLine)
                .frame(width: 1)

            ZStack(alignment: .bottom) {
                DetailRouter(selection: $selection, reviewStore: weeklyReviewStore)
                    .id(refreshID)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if showsCaptureBar {
                    CaptureBar()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 960, minHeight: 620)
        .background(Color.stPaper)
        .preferredColorScheme(.light)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                refreshID = UUID()
                weeklyReviewStore.reload()
            }
        }
        .onReceive(
            NotificationCenter.default
                .publisher(for: .NSPersistentStoreRemoteChange)
                .debounce(for: .milliseconds(250), scheduler: DispatchQueue.main)
        ) { _ in
            // CaptureBar sits outside the refreshID scope, so bumping is safe mid-type.
            // Fires when CloudKit actually delivers changes; on Mac that's typically
            // gated on the window becoming key (scenePhase .active above catches that).
            print("[probe] NSPersistentStoreRemoteChange fired, scene=\(describe(scenePhase))")
            refreshID = UUID()
            weeklyReviewStore.reload()
        }
        #if DEBUG
        // TEMPORARY sync-diagnostic probe. Remove when the Mac-sync debugging is done.
        // Fetches the store directly every 5s and logs the count. Pair this with
        // CKLoggingEnabled=true + CORE_DATA_CLOUDKIT_DEBUG=1 env vars to distinguish:
        //   (a) store count climbs while scene != .active  → import works, UI is the gate
        //   (b) store count only climbs when scene == .active → import itself is gated
        .onReceive(Timer.publish(every: 5, on: .main, in: .common).autoconnect()) { _ in
            let inboxCount = (try? modelContext.fetchCount(FetchDescriptor<InboxItem>())) ?? -1
            let taskCount = (try? modelContext.fetchCount(FetchDescriptor<StrikethruCore.Task>())) ?? -1
            print("[probe] store inbox=\(inboxCount) task=\(taskCount) scene=\(describe(scenePhase))")
        }
        #endif
        .onAppear {
            SampleData.seedIfNeeded(modelContext)
            weeklyReviewStore.reload()
        }
    }

    private func describe(_ phase: ScenePhase) -> String {
        switch phase {
        case .active: "active"
        case .inactive: "inactive"
        case .background: "background"
        @unknown default: "unknown"
        }
    }

    private var showsCaptureBar: Bool {
        switch selection {
        case .inbox, .today, .upcoming, .someday: true
        case .clarify, .weeklyReview, .project: false
        }
    }
}

private struct DetailRouter: View {
    @Binding var selection: SidebarSelection
    @Bindable var reviewStore: WeeklyReviewStore

    var body: some View {
        switch selection {
        case .inbox:
            InboxView {
                selection = .clarify
            }
        case .today:
            TaskListView(kind: .today)
        case .upcoming:
            TaskListView(kind: .upcoming)
        case .someday:
            TaskListView(kind: .someday)
        case .clarify:
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        MonoLabel(text: "CLARIFY", color: .stInkSoft, size: 10)
                        Text("Clarify the inbox.")
                            .font(STFont.serifTitle(42))
                            .foregroundStyle(Color.stInk)
                        Text("Process the oldest captured item first. Turn it into a task, a project, a someday, or trash it.")
                            .font(STFont.italic(14))
                            .foregroundStyle(Color.stInkSoft)
                    }
                    ClarifyQueueView(mode: .standalone)
                }
                .padding(.horizontal, 28)
                .padding(.top, 36)
                .padding(.bottom, 120)
            }
            .background(Color.stPaper)
        case .weeklyReview:
            WeeklyReviewView(store: reviewStore)
        case .project(let id):
            ProjectView(projectID: id)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(StrikethruStore.makeContainer(inMemory: true))
}
