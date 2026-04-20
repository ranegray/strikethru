//
//  TaskRowView.swift
//  strikethru
//

import SwiftUI
import SwiftData
import StrikethruCore

struct TaskRowView: View {
    let task: StrikethruCore.Task
    @Binding var expandedID: UUID?
    var showProject: Bool = true
    var highlighted: Bool = false

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Project.title) private var projects: [Project]

    private var isExpanded: Bool { expandedID == task.id }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                TaskCheckbox(isCompleted: task.status == .done) { toggleDone() }

                Button(action: toggleExpand) {
                    HStack(spacing: 8) {
                        Text(task.title)
                            .font(STFont.body(14))
                            .foregroundStyle(task.status == .done ? Color.stInkFaint : Color.stInk)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .overlay(
                                Rectangle()
                                    .fill(Color.stInkFaint)
                                    .frame(height: 1)
                                    .scaleEffect(x: task.status == .done ? 1 : 0, y: 1, anchor: .leading)
                            )
                            .animation(.easeOut(duration: 0.38), value: task.status)

                        if let chip = dateChipLabel {
                            DateChipView(text: chip)
                        }

                        if showProject, let project = task.project {
                            Text(project.title)
                                .font(STFont.body(12))
                                .foregroundStyle(Color.stInkSoft)
                        }

                        Spacer(minLength: 8)

                        Text(timeString(task.createdAt))
                            .font(STFont.mono(10))
                            .foregroundStyle(Color.stInkFaint)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 24)

            if isExpanded {
                expandedControls
            }
        }
        .background(
            Rectangle()
                .fill(rowBackground)
        )
    }

    private var rowBackground: Color {
        if isExpanded { return Color.stHighlight.opacity(0.35) }
        if highlighted { return Color.stHighlight.opacity(0.55) }
        return .clear
    }

    private var expandedControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                MonoLabel(text: "PROJECT", color: .stInkSoft, size: 9)
                    .frame(width: 54, alignment: .leading)
                Menu {
                    Button("None") { setProject(nil) }
                    if !projects.isEmpty { Divider() }
                    ForEach(projects) { p in
                        Button(p.title) { setProject(p) }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(task.project?.title ?? "None")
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

            HStack(spacing: 10) {
                MonoLabel(text: "WHEN", color: .stInkSoft, size: 9)
                    .frame(width: 54, alignment: .leading)
                HStack(spacing: 6) {
                    ForEach(DateChoice.allCases, id: \.self) { choice in
                        dateButton(choice)
                    }
                }
                Spacer()
            }

            HStack(spacing: 8) {
                Spacer()
                Button(action: trash) {
                    Text("Trash")
                        .font(STFont.mono(10, weight: .medium))
                        .tracking(1.0)
                        .foregroundStyle(Color.stInkSoft)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .strokeBorder(Color.stLineStrong, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 52)
        .padding(.bottom, 14)
    }

    private func dateButton(_ choice: DateChoice) -> some View {
        let current = DateChoice.from(date: task.scheduledDate)
        let selected = current == choice
        return Button {
            setDate(choice)
        } label: {
            Text(choice.label)
                .font(STFont.mono(10))
                .tracking(0.8)
                .foregroundStyle(selected ? Color.stPaper : Color.stInk)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 3)
                        .fill(selected ? Color.stInk : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .strokeBorder(selected ? Color.stInk : Color.stLineStrong, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func toggleExpand() {
        withAnimation(.easeInOut(duration: 0.15)) {
            expandedID = isExpanded ? nil : task.id
        }
    }

    private func toggleDone() {
        task.status = task.status == .done ? .active : .done
        try? modelContext.save()
    }

    private func setProject(_ project: Project?) {
        task.project = project
        try? modelContext.save()
    }

    private func setDate(_ choice: DateChoice) {
        task.scheduledDate = choice.resolvedDate
        try? modelContext.save()
    }

    private func trash() {
        modelContext.delete(task)
        try? modelContext.save()
        expandedID = nil
    }

    private var dateChipLabel: String? {
        let date = task.scheduledDate ?? task.dueDate
        guard let date else { return nil }
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f.string(from: date)
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }
}
