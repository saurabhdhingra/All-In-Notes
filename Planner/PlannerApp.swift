//
//  PlannerApp.swift
//  Planner
//
//  Created by Saurabh Dhingra on 09/06/25.
//

import SwiftUI
import SwiftData

@main
struct PlannerApp: App {

    /// Toggle iCloud sync here. It is **off by default** because SwiftData's
    /// CloudKit integration requires an iCloud container entitlement, which in
    /// turn requires a paid Apple Developer account and a provisioning profile
    /// with the iCloud capability. Turning this on without that setup makes the
    /// app crash on launch. See docs/CLOUDSYNC.md for the full enablement steps.
    private static let cloudSyncEnabled = false

    let sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Note.self,
            ContentBlock.self,
            MediaAttachment.self,
            Tag.self,
        ])

        let configuration: ModelConfiguration
        if cloudSyncEnabled {
            // Requires the iCloud + CloudKit capability and a matching container.
            // Replace the identifier with your container, e.g.
            // "iCloud.com.yourteam.Planner".
            configuration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false,
                cloudKitDatabase: .automatic
            )
        } else {
            configuration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false
            )
        }

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            AllNotesView()
        }
        .modelContainer(sharedModelContainer)
    }
}
