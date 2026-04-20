//
//  Components.swift
//  strikethru
//
//  Small UI primitives shared across inbox / project / sidebar views.
//

import SwiftUI
import SwiftData
import StrikethruCore

// MARK: - Checkbox

struct TaskCheckbox: View {
    var isCompleted: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .strokeBorder(Color.stInkFaint, lineWidth: 1)
                    .frame(width: 13, height: 13)
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Color.stInk)
                    .frame(width: 13, height: 13)
                    .scaleEffect(isCompleted ? 1 : 0.1)
                    .opacity(isCompleted ? 1 : 0)
            }
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: isCompleted)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Sidebar project checkbox (decorative, not tappable)

struct SidebarCheckbox: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .strokeBorder(Color.stInkFaint, lineWidth: 1)
            .frame(width: 10, height: 10)
    }
}

// MARK: - Date chip ("Tue", "Fri", "Thu")

struct DateChipView: View {
    let text: String
    var body: some View {
        Text(text)
            .font(STFont.mono(10, weight: .medium))
            .foregroundStyle(Color.stInk)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .overlay(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .strokeBorder(Color.stInkFaint.opacity(0.7), lineWidth: 1)
            )
    }
}

// MARK: - Group header ("TODAY", "YESTERDAY", "NEXT ACTIONS")

struct GroupHeader: View {
    let text: String
    var body: some View {
        MonoLabel(text: text, color: .stInkSoft, size: 10)
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 8)
    }
}

// MARK: - Weekly review card (bottom of sidebar)

struct WeeklyReviewCard: View {
    @Bindable var store: WeeklyReviewStore
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                MonoLabel(text: "WEEKLY REVIEW", color: .stInkSoft, size: 9)
                Text(store.cardTitle)
                    .font(STFont.body(13))
                    .foregroundStyle(Color.stInk)
                Text(store.cardSubtitle)
                    .font(STFont.body(12))
                    .foregroundStyle(store.isCompletedThisWeek ? Color.stAccent : Color.stInkSoft)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(isSelected ? Color.stHighlight.opacity(0.55) : Color.stPaper.opacity(0.5))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(isSelected ? Color.stAccent : Color.stLineStrong, lineWidth: isSelected ? 1 : 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Parse preview chips

struct ParseChip: View {
    enum Kind { case date, project }

    let text: String
    let kind: Kind

    var body: some View {
        Text(text)
            .font(STFont.mono(10, weight: .medium))
            .tracking(0.6)
            .foregroundStyle(Color.stInk)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .strokeBorder(border, lineWidth: 0.6)
            )
    }

    private var background: Color {
        switch kind {
        case .date: Color.stHighlight.opacity(0.55)
        case .project: Color.stPaperDeep
        }
    }

    private var border: Color {
        switch kind {
        case .date: Color.stAccent.opacity(0.4)
        case .project: Color.stLineStrong
        }
    }
}

struct ParseChipsRow: View {
    let capture: ParsedCapture

    var body: some View {
        HStack(spacing: 6) {
            if let hint = capture.dueDateHint {
                ParseChip(text: hint.uppercased(), kind: .date)
            }
            if let project = capture.projectHint {
                ParseChip(text: "#\(project)", kind: .project)
            }
        }
    }
}

// MARK: - Capture bar

struct CaptureBar: View {
    @Environment(\.modelContext) private var modelContext
    @State private var parsed: ParsedCapture = ParsedCapture(title: "")

    var body: some View {
        VStack(spacing: 0) {
            if parsed.hasHints {
                HStack(spacing: 6) {
                    ParseChipsRow(capture: parsed)
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 10)
                .padding(.bottom, 0)
                .background(Color.stPaperDeep.opacity(0.8))
            }

            HStack(spacing: 12) {
                Rectangle()
                    .fill(Color.stInk)
                    .frame(width: 7, height: 7)
                CaptureTextField(
                    placeholder: "Capture anything...",
                    font: NSFont(name: "InterTight-Medium", size: 14) ?? NSFont.systemFont(ofSize: 14, weight: .medium),
                    onTextChange: { parsed = InputParser.parse($0) },
                    onReturn: fileAndStay,
                    onCommandReturn: fileAndBlur
                )
                .frame(height: 20)
                Spacer(minLength: 8)
                MonoLabel(text: "↩ QUEUE · ⌘↩ FILE", color: .stInkFaint, size: 9)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(Color.stPaperDeep.opacity(0.8))
        }
        .overlay(
            Rectangle()
                .fill(Color.stLineStrong)
                .frame(height: 0.5),
            alignment: .top
        )
        .animation(.easeOut(duration: 0.15), value: parsed.hasHints)
    }

    private func fileAndStay(_ value: String) {
        _ = commit(value)
    }

    private func fileAndBlur(_ value: String) {
        _ = commit(value)
        DispatchQueue.main.async {
            NSApp.keyWindow?.makeFirstResponder(nil)
        }
    }

    private func commit(_ value: String) -> Bool {
        let parsed = InputParser.parse(value)
        let title = parsed.title
        guard !title.isEmpty else { return false }
        modelContext.insert(InboxItem(title: title, notes: InputParser.notesString(from: parsed)))
        try? modelContext.save()
        self.parsed = ParsedCapture(title: "")
        return true
    }
}
