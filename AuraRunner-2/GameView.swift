//
//  GameView.swift
//  Aura Runner
//

import SwiftUI
import SceneKit
import Combine

// This SwiftUI view hosts the SceneKit game scene.
struct GameView: View {
    @Environment(\.presentationMode) var presentationMode
    @Binding var orbCount: Int
    
    @StateObject var scene = GameScene()
    @StateObject private var progressManager = ProgressManager.shared
    @State private var showGameOver = false
    @State private var showNewHighScore = false
    @State private var showLevelUp = false

    var body: some View {
        ZStack(alignment: .center) {
            SceneView(
                scene: scene,
                options: [],
                delegate: scene
            )
            .edgesIgnoringSafeArea(.all)
            .onTapGesture {
                scene.firePlayerLaser()
            }
            .gesture(DragGesture(minimumDistance: 20, coordinateSpace: .local)
                .onEnded { value in
                    if abs(value.translation.width) > abs(value.translation.height) {
                        if value.translation.width < 0 { scene.swipeLeft() }
                        else { scene.swipeRight() }
                    } else {
                        if value.translation.height < 0 { scene.swipeUp() }
                        else { scene.swipeDown() }
                    }
                })
            
            // In-Game UI Overlay
            VStack {
                HStack(alignment: .center) {
                    // Health Display
                    HStack {
                        if scene.playerHealth > 0 {
                            ForEach(0..<scene.playerHealth, id: \.self) { _ in
                                Image(systemName: "heart.fill")
                                    .font(.title2)
                                    .foregroundColor(.red)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    // Score and Level Display
                    VStack(alignment: .trailing) {
                        Text("Score: \(scene.score)")
                        Text("Level: \(scene.currentLevel)")
                    }
                    .font(.system(.body, design: .rounded).weight(.bold))
                    .foregroundColor(.white)
                }
                .padding()
                .background(Color.black.opacity(0.2).blur(radius: 10))
                
                Spacer()
                
                // Boss Health Bar
                if scene.isBossActive {
                    VStack {
                        Text("BOSS")
                            .font(.headline)
                            .foregroundColor(.red)
                        ProgressView(value: scene.bossHealthPercentage)
                            .progressViewStyle(LinearProgressViewStyle(tint: .red))
                    }
                    .padding()
                }
            }
            .padding(.horizontal)

            // Level Up Text
            if showLevelUp {
                Text("Level Up!")
                    .font(.system(size: 80, weight: .bold, design: .rounded))
                    .foregroundColor(.yellow)
                    .transition(.scale.combined(with: .opacity))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            withAnimation { showLevelUp = false }
                        }
                    }
            }
            // --- Badge Alert ---
            if let badge = progressManager.justUnlockedBadge {
                BadgeUnlockedView(badge: badge)
                    .onAppear {
                        AudioManager.shared.playSoundEffect(filename: "level_up.mp3")
                        // Automatically dismiss the alert after a few seconds
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                            withAnimation {
                                progressManager.justUnlockedBadge = nil
                            }
                        }
                    }
            }
            // Game Over Screens
            if showNewHighScore {
                NewHighScoreView(score: scene.score) { name in
                    HighScoreManager.saveHighScore(playerName: name, score: scene.score)
                    showNewHighScore = false
                    showGameOver = true
                }
            } else if showGameOver {
                GameOverView(score: scene.score,
                             onRestart: {
                                scene.restartGame()
                                showGameOver = false
                             },
                             onRespawn: {
                                scene.respawnPlayer()
                                showGameOver = false
                             },
                             onMainMenu: {
                                presentationMode.wrappedValue.dismiss()
                             },
                             respawnsLeft: scene.respawnsLeft
                )
            }
        }
        .navigationBarHidden(true)
        .onDisappear {
            orbCount = CustomizationManager.loadOrbCount()
        }
        .onReceive(scene.gameOverPublisher) { showGameOver = true }
        .onReceive(scene.newHighScorePublisher) { showNewHighScore = true }
        .onReceive(scene.levelUpPublisher) { _ in
            AudioManager.shared.playSoundEffect(filename: "level_up.mp3")
            withAnimation { showLevelUp = true }
        }
    }
}

