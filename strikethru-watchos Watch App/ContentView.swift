//
//  ContentView.swift
//  strikethru-watchos Watch App
//
//  Capture-only screen. Tap → system text input, tap again → files to Inbox.
//

import SwiftUI
import SwiftData
import StrikethruCore

struct ContentView: View {
    var body: some View {
        TabView {
            CaptureScreen()
            InboxListScreen()
        }
        .tabViewStyle(.page)
        .background(Color.black.ignoresSafeArea())
    }
}

private struct CaptureScreen: View {
    @Environment(\.modelContext) private var modelContext
    @State private var captureText: String = ""
    @State private var justFiled: Bool = false

    private let accent = Color(red: 0.773, green: 0.196, blue: 0.102)  // #C5321A

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("CAPTURE")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Text(timeString())
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer().frame(height: 4)

            TextFieldLink(
                prompt: Text("Capture"),
                label: {
                    Text(displayText)
                        .font(.system(size: 16, weight: .regular, design: .serif))
                        .italic()
                        .foregroundStyle(captureText.isEmpty ? .white.opacity(0.5) : .white)
                        .lineLimit(3)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                },
                onSubmit: { result in
                    captureText = result
                    justFiled = false
                }
            )
            .buttonStyle(.plain)

            Spacer()

            Waveform(accent: accent)
                .frame(height: 18)

            Button(action: fileCurrent) {
                Text(hintText)
                    .font(.system(size: 9, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(accent)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(.plain)
            .disabled(captureText.isEmpty)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var displayText: String {
        if justFiled { return "Filed" }
        if captureText.isEmpty { return "Tap to capture…" }
        return "\"\(captureText)\""
    }

    private var hintText: String {
        if justFiled { return "FILED · TAP TO CAPTURE AGAIN" }
        if captureText.isEmpty { return "TAP TO CAPTURE" }
        return "TAP TO FILE"
    }

    private func timeString() -> String {
        let f = DateFormatter()
        f.dateFormat = "H:mm"
        return f.string(from: Date())
    }

    private func fileCurrent() {
        let trimmed = captureText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        modelContext.insert(InboxItem(title: trimmed))
        try? modelContext.save()
        captureText = ""
        justFiled = true
    }
}

private struct InboxListScreen: View {
    @Query(sort: \InboxItem.createdAt, order: .reverse) private var inbox: [InboxItem]

    private let accent = Color(red: 0.773, green: 0.196, blue: 0.102)  // #C5321A

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("INBOX")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Text("\(inbox.count)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(accent)
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 6)

            if inbox.isEmpty {
                Spacer()
                Text("Nothing captured yet.")
                    .font(.system(size: 13, design: .serif))
                    .italic()
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.horizontal, 14)
                Spacer()
            } else {
                List {
                    ForEach(inbox) { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.system(size: 14))
                                .foregroundStyle(.white)
                                .lineLimit(3)
                            Text(timeString(item.createdAt))
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.4))
                        }
                        .listRowBackground(Color.clear)
                    }
                    .onDelete(perform: delete)
                }
                .listStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @Environment(\.modelContext) private var modelContext

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(inbox[index])
        }
        try? modelContext.save()
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        if Calendar.current.isDateInToday(date) {
            f.dateFormat = "H:mm"
        } else {
            f.dateFormat = "MMM d, H:mm"
        }
        return f.string(from: date)
    }
}

private struct Waveform: View {
    let accent: Color
    let bars: Int = 32

    var body: some View {
        GeometryReader { geo in
            HStack(spacing: 2) {
                ForEach(0..<bars, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1, style: .continuous)
                        .fill(accent)
                        .frame(width: max(1, (geo.size.width - CGFloat(bars - 1) * 2) / CGFloat(bars)),
                               height: barHeight(at: i, total: geo.size.height))
                }
            }
            .frame(maxHeight: geo.size.height, alignment: .center)
        }
    }

    private func barHeight(at i: Int, total: CGFloat) -> CGFloat {
        let position = Double(i) / Double(bars - 1)
        let envelope = sin(position * .pi)
        let noise = (sin(Double(i) * 1.7) + 1) / 2
        let h = envelope * (0.4 + 0.6 * noise)
        return max(2, total * CGFloat(h))
    }
}

#Preview {
    ContentView()
        .modelContainer(StrikethruStore.makeContainer(inMemory: true))
}
