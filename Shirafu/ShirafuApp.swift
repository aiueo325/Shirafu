//
//  ShirafuApp.swift
//  Shirafu
//
//  Created by Aoi Ueno on 2026/03/04.
//

import SwiftUI
import SwiftData

@main
struct ShirafuApp: App {
    private let container: ModelContainer

    init() {
        let useInMemory = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        do {
            container = try ModelContainer(
                for: DrinkingSession.self,
                RecordCard.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: useInMemory)
            )
        } catch {
            fatalError("ModelContainer init failed: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    AppNotificationManager.shared.requestAuthorization()
                    AppNotificationManager.shared.refreshNotifications(using: container.mainContext)
                }
        }
        .modelContainer(container)
    }
}
