//
//  ContentView.swift
//  Aura Runner
//

import SwiftUI

// Main view that acts as the entry point of the app.
// It sets up the main menu screen.
struct ContentView: View {
    var body: some View {
        // Using a NavigationView to allow for potential navigation to other screens
        // like settings or character selection.
        NavigationView {
            MainMenuView()
                .navigationViewStyle(StackNavigationViewStyle())
                .navigationBarHidden(true) // Hide the default navigation bar for a custom look
        }
    }
}

// Preview provider for Xcode's canvas.
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
