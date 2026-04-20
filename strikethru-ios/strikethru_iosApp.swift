//
//  strikethru_iosApp.swift
//  strikethru-ios
//
//  iOS role: capture + view inbox and tasks.
//

import SwiftUI
import SwiftData
import StrikethruCore

@main
struct StrikethruIOSApp: App {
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
