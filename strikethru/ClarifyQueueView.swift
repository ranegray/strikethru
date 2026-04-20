//
//  ClarifyQueueView.swift
//  strikethru
//

import SwiftUI
import SwiftData
import StrikethruCore

private enum ClarifyOutcome {
    case task
    case project
    case someday
}

private enum ClarifyTaskSchedule: String, CaseIterable {
    case today
    case tomorrow
    case nextWeek

    var label: String {
        switch self {
        case .today: "Today"
        case .tomorrow: "Tomorrow"
        case .nextWeek: "Next Week"
        }
    }

    var date: Date {
        let start = Calendar.current.startOfDay(for: Date())
        switch self {
        case .today:
            return start
        case .tomorrow:
            return Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start
        case .nextWeek:
            return Calendar.current.date(byAdding: .day, value: 7, to: start) ?? start
        }
    }
}

private enum ClarifyProjectSchedule: String, CaseIterable {
    case today
    case tomorrow
    case nextWeek
    case someday

    var label: String {
        switch self {
        case .today: "Today"
        case .tomorrow: "Tomorrow"
        case .nextWeek: "Next Week"
        case .someday: "Someday"
        }
    }

    var date: Date? {
        let start = Calendar.current.startOfDay(for: Date())
        switch self {
        case .today:
            return start
        case .tomorrow:
            return Calendar.current.date(byAdding: .day, value: 1, to: start)
        case .nextWeek:
            return Calendar.current.date(byAdding: .day, value: 7, to: start)
        case .someday:
            return nil
        }
    }
}

struct ClarifyQueueView: View {
    enum Mode {
        case standalone
        case reviewStage
    }

    let mode: Mode

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \InboxItem.createdAt, order: .forward) private var inbox: [InboxItem]
    @Query(sort: \Project.title) private var projects: [Project]

    @State private var selectedOutcome: ClarifyOutcome?
    @State private var selectedProjectID: UUID?
    @State private var taskSchedule: ClarifyTaskSchedule?
    @State private var projectFirstActionTitle: String = ""
    @State private var projectSchedule: ClarifyProjectSchedule?
    @FocusState private var firstActionFocused: Bool

    private var currentItem: InboxItem? {
        inbox.first
    }

    private var activeProjects: [Project] {
        projects.filter { $0.status != .completed }
    }

    private var selectedProject: Project? {
        activeProjects.first(where: { $0.id == selectedProjectID })
    }

    var body: some View {
        Group {
            if let currentItem {
                queueCard(for: currentItem)
            } else {
                emptyState
            }
        }
        .onChange(of: currentItem?.id) { _, _ in
            resetForm()
        }
    }

    private func queueCard(for item: InboxItem) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    MonoLabel(text: mode == .standalone ? "CLARIFY" : "STAGE 1 · CLARIFY", color: .stInkSoft, size: 10)
                    Text(mode == .standalone ? "One thing at a time." : "Process the inbox before you move on.")
                        .font(STFont.serifTitle(30))
                        .foregroundStyle(Color.stInk)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    MonoLabel(text: "\(inbox.count) LEFT", color: .stInkSoft, size: 10)
                    Text(timeString(item.createdAt))
                        .font(STFont.mono(10))
                        .foregroundStyle(Color.stInkFaint)
                }
            }

            Text(item.title)
                .font(STFont.serifTitle(40))
                .foregroundStyle(Color.stInk)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)

            Text("Choose what this is. Keyboard shortcuts stay visible so you can stay in flow.")
                .font(STFont.italic(14))
                .foregroundStyle(Color.stInkSoft)

            HStack(spacing: 10) {
                outcomeButton("1", "Task", isSelected: selectedOutcome == .task) {
                    selectedOutcome = .task
                }
                .keyboardShortcut("1", modifiers: [])

                outcomeButton("2", "Project", isSelected: selectedOutcome == .project) {
                    selectedOutcome = .project
                    firstActionFocused = true
                }
                .keyboardShortcut("2", modifiers: [])

                outcomeButton("3", "Someday", isSelected: selectedOutcome == .someday) {
                    selectedOutcome = .someday
                }
                .keyboardShortcut("3", modifiers: [])

                Spacer()

                Button {
                    trash(item)
                } label: {
                    HStack(spacing: 8) {
                        Text("4")
                        Text("Trash")
                    }
                    .font(STFont.mono(11, weight: .medium))
                    .tracking(0.9)
                    .foregroundStyle(Color.stInkSoft)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.stLineStrong, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .keyboardShortcut("4", modifiers: [])
            }

            if let selectedOutcome {
                Divider()
                    .overlay(Color.stLineStrong)
                detailPane(item: item, outcome: selectedOutcome)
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

    @ViewBuilder
    private func detailPane(item: InboxItem, outcome: ClarifyOutcome) -> some View {
        switch outcome {
        case .task:
            VStack(alignment: .leading, spacing: 16) {
                projectPickerRow(label: "PROJECT")

                taskScheduleRow

                HStack {
                    Spacer()
                    Button("File Task") {
                        fileTask(item)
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
                    .disabled(taskSchedule == nil)
                    .keyboardShortcut(.defaultAction)
                }
            }

        case .project:
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    MonoLabel(text: "PROJECT", color: .stInkSoft, size: 9)
                    Text(item.title)
                        .font(STFont.body(15))
                        .foregroundStyle(Color.stInk)
                }

                VStack(alignment: .leading, spacing: 8) {
                    MonoLabel(text: "FIRST ACTION", color: .stInkSoft, size: 9)
                    TextField("What is the very next action?", text: $projectFirstActionTitle)
                        .textFieldStyle(.roundedBorder)
                        .font(STFont.body(14))
                        .focused($firstActionFocused)
                }

                projectScheduleRow

                HStack {
                    Spacer()
                    Button("Create Project") {
                        createProject(item)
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
                    .disabled(projectFirstActionTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || projectSchedule == nil)
                    .keyboardShortcut(.defaultAction)
                }
            }

        case .someday:
            VStack(alignment: .leading, spacing: 16) {
                projectPickerRow(label: "PROJECT")

                Text("This will be saved without a date so it shows up in Someday and gets pulled forward in review.")
                    .font(STFont.italic(14))
                    .foregroundStyle(Color.stInkSoft)

                HStack {
                    Spacer()
                    Button("Save Someday") {
                        saveSomeday(item)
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
        }
    }

    private func projectPickerRow(label: String) -> some View {
        HStack(spacing: 12) {
            MonoLabel(text: label, color: .stInkSoft, size: 9)
                .frame(width: 54, alignment: .leading)
            Menu {
                Button("None") { selectedProjectID = nil }
                if activeProjects.isEmpty == false { Divider() }
                ForEach(activeProjects) { project in
                    Button(project.title) { selectedProjectID = project.id }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(selectedProject?.title ?? "None")
                        .font(STFont.body(13))
                        .foregroundStyle(Color.stInk)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color.stInkSoft)
                }
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Spacer()
        }
    }

    private func outcomeButton(
        _ shortcut: String,
        _ title: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(shortcut)
                    .font(STFont.mono(10))
                    .foregroundStyle(isSelected ? Color.stPaper : Color.stInkSoft)
                Text(title)
                    .font(STFont.body(13))
                    .foregroundStyle(isSelected ? Color.stPaper : Color.stInk)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? Color.stInk : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isSelected ? Color.stInk : Color.stLineStrong, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var taskScheduleRow: some View {
        HStack(alignment: .top, spacing: 12) {
            MonoLabel(text: "WHEN", color: .stInkSoft, size: 9)
                .frame(width: 54, alignment: .leading)
                .padding(.top, 6)

            HStack(spacing: 8) {
                ForEach(ClarifyTaskSchedule.allCases, id: \.self) { option in
                    Button {
                        taskSchedule = option
                    } label: {
                        Text(option.label)
                            .font(STFont.mono(10))
                            .tracking(0.8)
                            .foregroundStyle(taskSchedule == option ? Color.stPaper : Color.stInk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(taskSchedule == option ? Color.stInk : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .strokeBorder(taskSchedule == option ? Color.stInk : Color.stLineStrong, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer()
        }
    }

    private var projectScheduleRow: some View {
        HStack(alignment: .top, spacing: 12) {
            MonoLabel(text: "SCHEDULE", color: .stInkSoft, size: 9)
                .frame(width: 54, alignment: .leading)
                .padding(.top, 6)

            HStack(spacing: 8) {
                ForEach(ClarifyProjectSchedule.allCases, id: \.self) { option in
                    Button {
                        projectSchedule = option
                    } label: {
                        Text(option.label)
                            .font(STFont.mono(10))
                            .tracking(0.8)
                            .foregroundStyle(projectSchedule == option ? Color.stPaper : Color.stInk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(projectSchedule == option ? Color.stInk : Color.clear)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .strokeBorder(projectSchedule == option ? Color.stInk : Color.stLineStrong, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer()
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            MonoLabel(text: mode == .standalone ? "CLARIFY" : "STAGE 1 · CLARIFY", color: .stInkSoft, size: 10)
            Text(mode == .standalone ? "Nothing left to clarify." : "Inbox clarified. You can move to the next stage.")
                .font(STFont.serifTitle(30))
                .foregroundStyle(Color.stInk)
            Text("New captures will show up here oldest-first.")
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

    private func fileTask(_ item: InboxItem) {
        guard let taskSchedule else { return }
        _ = try? ClarifyProcessor.fileTask(
            from: item,
            scheduledDate: taskSchedule.date,
            project: selectedProject,
            in: modelContext
        )
    }

    private func createProject(_ item: InboxItem) {
        let actionTitle = projectFirstActionTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard actionTitle.isEmpty == false, let projectSchedule else { return }
        _ = try? ClarifyProcessor.fileProject(
            from: item,
            firstActionTitle: actionTitle,
            firstActionDate: projectSchedule.date,
            in: modelContext
        )
    }

    private func saveSomeday(_ item: InboxItem) {
        _ = try? ClarifyProcessor.fileSomedayTask(
            from: item,
            project: selectedProject,
            in: modelContext
        )
    }

    private func trash(_ item: InboxItem) {
        try? ClarifyProcessor.trash(item, in: modelContext)
    }

    private func resetForm() {
        selectedOutcome = nil
        selectedProjectID = nil
        taskSchedule = nil
        projectFirstActionTitle = ""
        projectSchedule = nil
        firstActionFocused = false
    }

    private func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE h:mm a"
        return formatter.string(from: date)
    }
}
