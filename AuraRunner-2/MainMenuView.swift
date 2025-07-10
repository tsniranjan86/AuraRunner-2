//
//  MainMenuView.swift
//  Aura Runner
//

import SwiftUI
import SceneKit

// The main menu view for the game "Aura Runner".
struct MainMenuView: View {
    
    @State private var titleIsPulsing = false
    @State private var orbCount = CustomizationManager.loadOrbCount()

    var body: some View {
        ZStack {
            // MARK: - BACKGROUND
            Color.black.edgesIgnoringSafeArea(.all)
            StarfieldView().edgesIgnoringSafeArea(.all)

            // MARK: - MAIN CONTENT
            VStack(spacing: 25) {
                Spacer()
                
                Text("Aura Runner")
                    .font(.system(size: 70, weight: .light, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .cyan.opacity(0.8), radius: 10, x: 0, y: 0)
                    .scaleEffect(titleIsPulsing ? 1.05 : 1.0)
                    .onAppear() {
                        withAnimation(Animation.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                            self.titleIsPulsing.toggle()
                        }
                    }

                Spacer()
                
                // Navigation Buttons
                NavigationLink(destination: GameView(orbCount: $orbCount)) {
                    MenuButtonView(title: "Play", iconName: "play.fill")
                }
                NavigationLink(destination: HighScoreView()) {
                    MenuButtonView(title: "High Scores", iconName: "list.star")
                }
                NavigationLink(destination: ChallengesView()) {
                    MenuButtonView(title: "Challenges", iconName: "rosette")
                }
                NavigationLink(destination: CustomizeView(orbCount: $orbCount)) {
                    MenuButtonView(title: "Customize", iconName: "person.fill")
                }
                NavigationLink(destination: SettingsView()) {
                    MenuButtonView(title: "Settings", iconName: "gearshape.fill")
                }
                
                Spacer()
            }
            .padding(.horizontal, 40)
        }
    }
}

