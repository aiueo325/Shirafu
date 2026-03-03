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
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [DrinkingSession.self, RecordCard.self])
    }
}
