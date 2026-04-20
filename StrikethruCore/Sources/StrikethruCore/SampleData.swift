//
//  SampleData.swift
//  StrikethruCore
//
//  One-time wipe of any legacy mock data seeded before CloudKit was enabled.
//  Runs once, keyed on UserDefaults, then is a no-op. Safe to call on every launch.
//

import Foundation
import SwiftData

public enum SampleData {
    private static let wipedKey = "StrikethruCore.SampleData.didWipeLegacySeed.v3"

    public static func seedIfNeeded(_ context: ModelContext) {
        guard UserDefaults.standard.bool(forKey: wipedKey) == false else { return }

        if let items = try? context.fetch(FetchDescriptor<InboxItem>()) {
            items.forEach(context.delete)
        }
        if let tasks = try? context.fetch(FetchDescriptor<Task>()) {
            tasks.forEach(context.delete)
        }
        if let projects = try? context.fetch(FetchDescriptor<Project>()) {
            projects.forEach(context.delete)
        }
        if let areas = try? context.fetch(FetchDescriptor<Area>()) {
            areas.forEach(context.delete)
        }
        try? context.save()

        UserDefaults.standard.set(true, forKey: wipedKey)
    }
}
