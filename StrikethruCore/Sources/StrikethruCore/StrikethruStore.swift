import Foundation
import SwiftData

public enum StrikethruStore {
    public static let appGroupIdentifier = "group.ranegray.strikethru"
    public static let cloudKitContainerIdentifier = "iCloud.ranegray.strikethru"
    public static let storeFileName = "Strikethru.store"

    public static var schema: Schema {
        Schema([
            InboxItem.self,
            Task.self,
            Project.self,
            Area.self,
        ])
    }

    public static func makeContainer(inMemory: Bool = false) -> ModelContainer {
        let schema = schema
        let configuration: ModelConfiguration

        if inMemory {
            configuration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: true,
                cloudKitDatabase: .none
            )
        } else {
            let groupURL = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: appGroupIdentifier
            )
            if let storeURL = groupURL?.appendingPathComponent(storeFileName) {
                configuration = ModelConfiguration(
                    schema: schema,
                    url: storeURL,
                    cloudKitDatabase: .private(cloudKitContainerIdentifier)
                )
            } else {
                configuration = ModelConfiguration(
                    schema: schema,
                    cloudKitDatabase: .private(cloudKitContainerIdentifier)
                )
            }
        }

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            let nsError = error as NSError
            print("[StrikethruStore] ModelContainer load failed: \(error)")
            print("[StrikethruStore] userInfo: \(nsError.userInfo)")
            if let underlying = nsError.userInfo[NSUnderlyingErrorKey] {
                print("[StrikethruStore] underlying: \(underlying)")
            }
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }
}
