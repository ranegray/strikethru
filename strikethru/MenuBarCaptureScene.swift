//
//  MenuBarCaptureScene.swift
//  strikethru
//
//  Menu-bar status item with a popover for quick capture.
//

import SwiftUI
import SwiftData

struct MenuBarCaptureScene: Scene {
    let container: ModelContainer

    var body: some Scene {
        MenuBarExtra {
            QuickCaptureView()
                .modelContainer(container)
        } label: {
            Image(systemName: "strikethrough")
        }
        .menuBarExtraStyle(.window)
    }
}
