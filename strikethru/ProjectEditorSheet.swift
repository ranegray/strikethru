//
//  ProjectEditorSheet.swift
//  strikethru
//

import SwiftUI
import SwiftData
import StrikethruCore

struct ProjectEditorSheet: View {
    let project: Project

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var title: String
    @State private var notes: String
    @State private var reviewCadence: ReviewCadence
    @State private var status: ProjectStatus

    init(project: Project) {
        self.project = project
        _title = State(initialValue: project.title)
        _notes = State(initialValue: project.notes ?? "")
        _reviewCadence = State(initialValue: project.reviewCadence)
        _status = State(initialValue: project.status)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Edit Project")
                .font(STFont.serifTitle(28))
                .foregroundStyle(Color.stInk)

            VStack(alignment: .leading, spacing: 8) {
                editorLabel("OUTCOME")
                TextField("Outcome", text: $title)
                    .textFieldStyle(.roundedBorder)
            }

            VStack(alignment: .leading, spacing: 8) {
                editorLabel("NOTES")
                TextEditor(text: $notes)
                    .font(STFont.body(13))
                    .foregroundStyle(Color.stInk)
                    .frame(height: 140)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.stLineStrong, lineWidth: 1)
                    )
            }

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    editorLabel("REVIEW")
                    Picker("Review", selection: $reviewCadence) {
                        ForEach(ReviewCadence.allCases, id: \.self) { cadence in
                            Text(cadence.label).tag(cadence)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                }

                VStack(alignment: .leading, spacing: 8) {
                    editorLabel("STATUS")
                    Picker("Status", selection: $status) {
                        Text("Active").tag(ProjectStatus.active)
                        Text("Someday").tag(ProjectStatus.somedayMaybe)
                        Text("Completed").tag(ProjectStatus.completed)
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                }
            }

            Spacer(minLength: 0)

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) {
                    dismiss()
                }
                Button("Save") {
                    save()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 460, height: 420)
        .background(Color.stPaper)
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        project.title = trimmedTitle
        project.notes = trimmedNotes.isEmpty ? nil : trimmedNotes
        project.reviewCadence = reviewCadence
        project.status = status
        try? modelContext.save()
        dismiss()
    }

    private func editorLabel(_ text: String) -> some View {
        MonoLabel(text: text, color: .stInkSoft, size: 10)
    }
}
