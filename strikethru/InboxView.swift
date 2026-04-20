//
//  InboxView.swift
//  strikethru
//

import SwiftUI
import SwiftData
import StrikethruCore

struct InboxView: View {
    var onClarify: (() -> Void)? = nil

    @Query(sort: \InboxItem.createdAt, order: .reverse) private var inbox: [InboxItem]
    @State private var expandedID: UUID?
    @State private var graceIDs: Set<UUID> = []
    @State private var showCompleted: Bool = false

    private let graceWindow: TimeInterval = 1.5

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                if !todayItems.isEmpty {
                    GroupHeader(text: "TODAY")
                    ForEach(todayItems) { item in
                        row(for: item)
                    }
                }

                if !yesterdayItems.isEmpty {
                    GroupHeader(text: "YESTERDAY")
                    ForEach(yesterdayItems) { item in
                        row(for: item)
                    }
                }

                if !olderItems.isEmpty {
                    GroupHeader(text: "EARLIER")
                    ForEach(olderItems) { item in
                        row(for: item)
                    }
                }

                if visibleItems.isEmpty {
                    Text("Nothing to process. Capture something with ⌘N.")
                        .font(STFont.italic(14))
                        .foregroundStyle(Color.stInkSoft)
                        .padding(.horizontal, 24)
                        .padding(.top, 40)
                }

                if !completedItems.isEmpty {
                    completedSection
                }

                Spacer().frame(height: 72)
            }
        }
        .background(Color.stPaper)
    }

    private func row(for item: InboxItem) -> some View {
        InboxItemRow(
            item: item,
            expandedID: $expandedID,
            onDidMarkDone: { beginGrace(for: $0) }
        )
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var completedSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showCompleted.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color.stInkSoft)
                        .rotationEffect(.degrees(showCompleted ? 90 : 0))
                    MonoLabel(text: "COMPLETED · \(completedItems.count)", color: .stInkSoft, size: 10)
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 28)
                .padding(.bottom, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showCompleted {
                ForEach(completedItems) { item in
                    InboxItemRow(
                        item: item,
                        expandedID: $expandedID,
                        onDidMarkDone: { _ in }
                    )
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Inbox")
                    .font(STFont.serifTitle(38))
                    .foregroundStyle(Color.stInk)
                Spacer()
                HStack(spacing: 14) {
                    if let onClarify {
                        Button(action: onClarify) {
                            Text("Clarify Inbox")
                                .font(STFont.mono(10, weight: .medium))
                                .tracking(1.0)
                                .foregroundStyle(Color.stInk)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5)
                                        .strokeBorder(Color.stLineStrong, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    MonoLabel(text: "\(pendingItems.count) UNPROCESSED", color: .stInkSoft, size: 10)
                    Text("·").foregroundStyle(Color.stInkFaint)
                    MonoLabel(text: "⌘N TO CAPTURE", color: .stInkSoft, size: 10)
                }
            }

            Text("Everything you've captured, in the order you captured it. Click any item to file it into a project with a date, or trash it.")
                .font(STFont.italic(14))
                .foregroundStyle(Color.stInkSoft)
                .frame(maxWidth: 600, alignment: .leading)
        }
        .padding(.horizontal, 24)
        .padding(.top, 40)
        .padding(.bottom, 16)
    }

    private var pendingItems: [InboxItem] {
        inbox.filter { $0.completedAt == nil }
    }

    private var visibleItems: [InboxItem] {
        inbox.filter { $0.completedAt == nil || graceIDs.contains($0.id) }
    }

    private var completedItems: [InboxItem] {
        inbox.filter { $0.completedAt != nil && !graceIDs.contains($0.id) }
    }

    private var todayItems: [InboxItem] {
        visibleItems.filter { Calendar.current.isDateInToday($0.createdAt) }
    }

    private var yesterdayItems: [InboxItem] {
        visibleItems.filter { Calendar.current.isDateInYesterday($0.createdAt) }
    }

    private var olderItems: [InboxItem] {
        visibleItems.filter {
            !Calendar.current.isDateInToday($0.createdAt) &&
            !Calendar.current.isDateInYesterday($0.createdAt)
        }
    }

    private func beginGrace(for item: InboxItem) {
        let id = item.id
        graceIDs.insert(id)
        _Concurrency.Task { @MainActor in
            try? await _Concurrency.Task.sleep(nanoseconds: UInt64(graceWindow * 1_000_000_000))
            withAnimation(.easeOut(duration: 0.35)) {
                _ = graceIDs.remove(id)
            }
        }
    }
}

private struct InboxItemRow: View {
    let item: InboxItem
    @Binding var expandedID: UUID?
    var onDidMarkDone: (InboxItem) -> Void = { _ in }

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Project.title) private var projects: [Project]

    @State private var pickedProject: Project?
    @State private var dateChoice: DateChoice = .none

    private var isExpanded: Bool { expandedID == item.id }

    private var isDone: Bool { item.completedAt != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                TaskCheckbox(isCompleted: isDone) { toggleDone() }

                Button(action: toggleExpand) {
                    HStack(spacing: 8) {
                        Text(item.title)
                            .font(STFont.body(14))
                            .foregroundStyle(isDone ? Color.stInkFaint : Color.stInk)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .overlay(
                                Rectangle()
                                    .fill(Color.stInkFaint)
                                    .frame(height: 1)
                                    .scaleEffect(x: isDone ? 1 : 0, y: 1, anchor: .leading)
                            )
                            .animation(.easeOut(duration: 0.38), value: isDone)

                        Spacer(minLength: 8)

                        Text(timeString(item.createdAt))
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
                .fill(isExpanded ? Color.stHighlight.opacity(0.35) : Color.clear)
        )
    }

    private func toggleExpand() {
        withAnimation(.easeInOut(duration: 0.15)) {
            if isExpanded {
                expandedID = nil
            } else {
                expandedID = item.id
                pickedProject = nil
                dateChoice = .none
            }
        }
    }

    private func toggleDone() {
        let wasDone = isDone
        item.completedAt = wasDone ? nil : Date()
        try? modelContext.save()
        if !wasDone {
            onDidMarkDone(item)
        }
    }

    private var expandedControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                MonoLabel(text: "PROJECT", color: .stInkSoft, size: 9)
                    .frame(width: 54, alignment: .leading)
                Menu {
                    Button("None") { pickedProject = nil }
                    if !projects.isEmpty { Divider() }
                    ForEach(projects) { p in
                        Button(p.title) { pickedProject = p }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(pickedProject?.title ?? "None")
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

                Button(action: file) {
                    Text("File")
                        .font(STFont.mono(10, weight: .medium))
                        .tracking(1.0)
                        .foregroundStyle(Color.stPaper)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.stInk)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 52)
        .padding(.bottom, 14)
    }

    private func dateButton(_ choice: DateChoice) -> some View {
        let selected = dateChoice == choice
        return Button {
            dateChoice = selected ? .none : choice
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

    private func file() {
        let task = StrikethruCore.Task(
            title: item.title,
            scheduledDate: dateChoice.resolvedDate,
            project: pickedProject
        )
        modelContext.insert(task)
        modelContext.delete(item)
        try? modelContext.save()
        expandedID = nil
    }

    private func trash() {
        modelContext.delete(item)
        try? modelContext.save()
        expandedID = nil
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }
}
