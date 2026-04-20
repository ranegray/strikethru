//
//  InboxScreen.swift
//  strikethru-ios
//

import SwiftUI
import SwiftData
import StrikethruCore

struct InboxScreen: View {
    @Query(sort: \InboxItem.createdAt, order: .reverse) private var inbox: [InboxItem]
    @State private var expandedID: UUID?
    @State private var graceIDs: Set<UUID> = []
    @State private var showCompleted: Bool = false

    private let graceWindow: TimeInterval = 1.5

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 12)

                    if !todayItems.isEmpty {
                        sectionLabel("TODAY")
                        ForEach(todayItems) { item in
                            row(for: item)
                        }
                    }

                    if !yesterdayItems.isEmpty {
                        sectionLabel("YESTERDAY")
                        ForEach(yesterdayItems) { item in
                            row(for: item)
                        }
                    }

                    if !olderItems.isEmpty {
                        sectionLabel("EARLIER")
                        ForEach(olderItems) { item in
                            row(for: item)
                        }
                    }

                    if visibleItems.isEmpty {
                        Text("Nothing to process. Capture something below.")
                            .font(STFont.italic(14))
                            .foregroundStyle(Color.stInkSoft)
                            .padding(.horizontal, 20)
                            .padding(.top, 40)
                    }

                    if !completedItems.isEmpty {
                        completedSection
                    }

                    Spacer().frame(height: 120)
                }
            }
            .refreshable { await refreshDelay() }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.stPaper.ignoresSafeArea())

            iOSCaptureBar()
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
        }
        .background(Color.stPaper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(for item: InboxItem) -> some View {
        iOSInboxRow(
            item: item,
            expandedID: $expandedID,
            onDidMarkDone: { beginGrace(for: $0) }
        )
    }

    private var completedSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showCompleted.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.stInkSoft)
                        .rotationEffect(.degrees(showCompleted ? 90 : 0))
                    MonoLabel(text: "COMPLETED · \(completedItems.count)", color: .stInkSoft, size: 10)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 8)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showCompleted {
                ForEach(completedItems) { item in
                    iOSInboxRow(
                        item: item,
                        expandedID: $expandedID,
                        onDidMarkDone: { _ in }
                    )
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            MonoLabel(text: "\(pendingItems.count) UNPROCESSED", size: 10)
            Text("Inbox")
                .font(STFont.serifTitle(42))
                .foregroundStyle(Color.stInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sectionLabel(_ text: String) -> some View {
        MonoLabel(text: text, size: 10)
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 6)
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

struct iOSInboxRow: View {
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
            HStack(alignment: .top, spacing: 12) {
                iOSTaskCheckbox(isCompleted: isDone) { toggleDone() }
                    .padding(.top, 3)

                Button(action: toggleExpand) {
                    HStack(alignment: .top, spacing: 8) {
                        Text(item.title)
                            .font(STFont.body(15))
                            .foregroundStyle(isDone ? Color.stInkFaint : Color.stInk)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                            .strikeSweep(isDone)

                        Spacer(minLength: 8)

                        Text(timeString(item.createdAt))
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
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                MonoLabel(text: "PROJECT", color: .stInkSoft, size: 9)
                    .frame(width: 58, alignment: .leading)
                Menu {
                    Button("None") { pickedProject = nil }
                    if !projects.isEmpty { Divider() }
                    ForEach(projects) { p in
                        Button(p.title) { pickedProject = p }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(pickedProject?.title ?? "None")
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

                Button(action: file) {
                    Text("File")
                        .font(STFont.mono(10, weight: .medium))
                        .tracking(1.0)
                        .foregroundStyle(Color.stPaper)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.stInk)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 46)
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

@MainActor
func refreshDelay() async {
    try? await _Concurrency.Task.sleep(for: .milliseconds(500))
}
