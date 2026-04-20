//
//  iOSCaptureBar.swift
//  strikethru-ios
//

import SwiftUI
import SwiftData
import StrikethruCore

struct iOSCaptureBar: View {
    @Environment(\.modelContext) private var modelContext
    @State private var text: String = ""
    @State private var parsed: ParsedCapture = ParsedCapture(title: "")
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 6) {
            if parsed.hasHints {
                HStack(spacing: 6) {
                    iOSParseChipsRow(capture: parsed)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 8)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            HStack(spacing: 12) {
                Rectangle()
                    .fill(Color.stInk)
                    .frame(width: 8, height: 8)

                TextField("Capture anything...", text: $text)
                    .font(STFont.body(16, weight: .medium))
                    .foregroundStyle(Color.stInk)
                    .tint(Color.stInk)
                    .focused($focused)
                    .submitLabel(.next)
                    .onChange(of: text) { _, new in
                        parsed = InputParser.parse(new)
                    }
                    .onSubmit(fileAndStay)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.stPaperDeep)
                    .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 2)
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(focused ? Color.stInk.opacity(0.25) : Color.stLineStrong, lineWidth: 0.5)
            )
        }
        .animation(.easeOut(duration: 0.15), value: focused)
        .animation(.easeOut(duration: 0.2), value: parsed.hasHints)
    }

    private func fileAndStay() {
        _ = commit()
        focused = true
    }

    @discardableResult
    private func commit() -> Bool {
        let parsedNow = InputParser.parse(text)
        let title = parsedNow.title
        guard !title.isEmpty else { return false }
        modelContext.insert(InboxItem(title: title, notes: InputParser.notesString(from: parsedNow)))
        try? modelContext.save()
        text = ""
        parsed = ParsedCapture(title: "")
        return true
    }
}

private struct iOSParseChip: View {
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

private struct iOSParseChipsRow: View {
    let capture: ParsedCapture

    var body: some View {
        HStack(spacing: 6) {
            if let hint = capture.dueDateHint {
                iOSParseChip(text: hint.uppercased(), kind: .date)
            }
            if let project = capture.projectHint {
                iOSParseChip(text: "#\(project)", kind: .project)
            }
        }
    }
}
