//
//  strikethru_watchosApp.swift
//  strikethru-watchos Watch App
//
//  watchOS role: capture only (new InboxItem).
//

import SwiftUI
import SwiftData
import StrikethruCore

@main
struct StrikethruWatchOSApp: App {
    init() {
        FontRegistrar.registerBundledFonts()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(StrikethruStore.makeContainer())
    }
}
