//
//  QuickCaptureView.swift
//  strikethru
//
//  Popover content for the menu bar capture surface.
//

import SwiftUI
import SwiftData
import StrikethruCore

struct QuickCaptureView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var text: String = ""
    @State private var parsed: ParsedCapture = ParsedCapture(title: "")
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                MonoLabel(text: "CAPTURE", color: .stInkSoft, size: 9)
                Text("Drop it in. Clarify later.")
                    .font(STFont.italic(13))
                    .foregroundStyle(Color.stInkSoft)
            }

            HStack(spacing: 10) {
                Rectangle()
                    .fill(Color.stInk)
                    .frame(width: 7, height: 7)
                TextField("Capture anything...", text: $text)
                    .textFieldStyle(.plain)
                    .font(STFont.body(14, weight: .medium))
                    .foregroundStyle(Color.stInk)
                    .tint(Color.stInk)
                    .focused($focused)
                    .onChange(of: text) { _, new in
                        parsed = InputParser.parse(new)
                    }
                    .onKeyPress(.return, phases: .down) { press in
                        if press.modifiers.contains(.command) {
                            fileAndClose()
                        } else {
                            fileAndStay()
                        }
                        return .handled
                    }
            }
            .padding(10)
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(Color.stLineStrong, lineWidth: 0.8)
            )

            if parsed.hasHints {
                ParseChipsRow(capture: parsed)
            }

            HStack(spacing: 10) {
                MonoLabel(text: "↩ QUEUE", color: .stInkFaint, size: 9)
                Text("·").foregroundStyle(Color.stInkFaint)
                MonoLabel(text: "⌘↩ FILE & CLOSE", color: .stInkFaint, size: 9)
                Spacer()
            }
        }
        .padding(18)
        .frame(width: 360)
        .background(Color.stPaper)
        .preferredColorScheme(.light)
        .onAppear { focused = true }
    }

    private func fileAndStay() {
        _ = commit()
    }

    private func fileAndClose() {
        if commit() {
            dismiss()
        } else {
            dismiss()
        }
    }

    private func commit() -> Bool {
        let parsed = InputParser.parse(text)
        let title = parsed.title
        guard !title.isEmpty else { return false }
        modelContext.insert(InboxItem(title: title, notes: InputParser.notesString(from: parsed)))
        try? modelContext.save()
        text = ""
        self.parsed = ParsedCapture(title: "")
        return true
    }
}
