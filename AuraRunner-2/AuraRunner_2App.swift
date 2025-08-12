//
//  AuraRunner_2App.swift
//  AuraRunner-2`
//

import SwiftUI
import SwiftData

@main
struct AuraRunner_2App: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    // Start the music when the app appears
                    AudioManager.shared.playBackgroundMusic(filename: "background_music.mp3")
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
