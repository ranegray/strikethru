//
//  strikethruApp.swift
//  strikethru
//
//  macOS role: full GTD processing — inbox triage, task organization, project management.
//

import SwiftUI
import SwiftData
import StrikethruCore

@main
struct StrikethruApp: App {
    private let container = StrikethruStore.makeContainer()

    init() {
        FontRegistrar.registerBundledFonts()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .modelContainer(container)

        MenuBarCaptureScene(container: container)
    }
}
