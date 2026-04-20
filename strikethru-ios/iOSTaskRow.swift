//
//  iOSTaskRow.swift
//  strikethru-ios
//

import SwiftUI
import SwiftData
import StrikethruCore

struct iOSTaskRow: View {
    let task: StrikethruCore.Task
    @Binding var expandedID: UUID?
    var showProject: Bool = true

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Project.title) private var projects: [Project]

    private var isExpanded: Bool { expandedID == task.id }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                iOSTaskCheckbox(isCompleted: task.status == .done, action: toggleDone)
                    .padding(.top, 2)

                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        expandedID = isExpanded ? nil : task.id
                    }
                } label: {
                    HStack(alignment: .top, spacing: 8) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(task.title)
                                .font(STFont.body(15))
                                .foregroundStyle(task.status == .done ? Color.stInkFaint : Color.stInk)
                                .lineLimit(3)
                                .multilineTextAlignment(.leading)
                                .strikeSweep(task.status == .done)

                            HStack(spacing: 8) {
                                if let chip = dateChipLabel {
                                    Text(chip)
                                        .font(STFont.mono(10, weight: .medium))
                                        .foregroundStyle(Color.stInk)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                .strokeBorder(Color.stInkFaint.opacity(0.7), lineWidth: 1)
                                        )
                                }
                                if showProject, let project = task.project {
                                    Text(project.title)
                                        .font(STFont.body(12))
                                        .foregroundStyle(Color.stInkSoft)
                                }
                            }
                        }

                        Spacer(minLength: 8)

                        Text(timeString(task.createdAt))
                            .font(STFont.mono(10))
                            .foregroundStyle(Color.stInkFaint)
                            .padding(.top, 3)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)

            if isExpanded {
                expandedControls
            }
        }
        .background(
            Rectangle()
                .fill(isExpanded ? Color.stHighlight.opacity(0.35) : Color.clear)
        )
    }

    private var expandedControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                MonoLabel(text: "PROJECT", color: .stInkSoft, size: 9)
                    .frame(width: 58, alignment: .leading)
                Menu {
                    Button("None") { setProject(nil) }
                    if !projects.isEmpty { Divider() }
                    ForEach(projects) { p in
                        Button(p.title) { setProject(p) }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(task.project?.title ?? "None")
                            .font(STFont.body(14))
                            .foregroundStyle(Color.stInk)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color.stInkSoft)
                    }
                }
                Spacer()
            }

            HStack(alignment: .top, spacing: 10) {
                MonoLabel(text: "WHEN", color: .stInkSoft, size: 9)
                    .frame(width: 58, alignment: .leading)
                    .padding(.top, 6)
                HStack(spacing: 6) {
                    ForEach(DateChoice.allCases, id: \.self) { choice in
                        dateButton(choice)
                    }
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Spacer()
                Button(action: trash) {
                    Text("Trash")
                        .font(STFont.mono(10, weight: .medium))
                        .tracking(1.0)
                        .foregroundStyle(Color.stInkSoft)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(Color.stLineStrong, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 46)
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
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(selected ? Color.stInk : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(selected ? Color.stInk : Color.stLineStrong, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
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
        f.dateFormat = "EEE, MMM d"
        return f.string(from: date)
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }
}
