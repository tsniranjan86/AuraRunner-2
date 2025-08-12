//
//  HelperViews.swift
//  Aura Runner
//

import SwiftUI
import SceneKit

// A wrapper to make UIVisualEffectView usable in SwiftUI.
struct VisualEffectView: UIViewRepresentable {
    var effect: UIVisualEffect?
    func makeUIView(context: UIViewRepresentableContext<Self>) -> UIVisualEffectView { UIVisualEffectView() }
    func updateUIView(_ uiView: UIVisualEffectView, context: UIViewRepresentableContext<Self>) { uiView.effect = effect }
}

// Our standard button, with a slick frosted-glass look!
struct MenuButtonView: View {
    let title: String
    let iconName: String
    var isDisabled: Bool = false

    var body: some View {
        HStack {
            Image(systemName: iconName)
            Text(title)
        }
        .font(.system(.title2, design: .rounded).weight(.bold))
        .frame(minWidth: 0, maxWidth: .infinity)
        .padding()
        .foregroundColor(.white)
        .background(
            ZStack {
                VisualEffectView(effect: UIBlurEffect(style: .dark))
                Color.white.opacity(isDisabled ? 0.05 : 0.15)
            }
        )
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.4), radius: 10, x: 0, y: 10)
    }
}

// The background view for all pop-up modals
struct ModalBackgroundView: View {
    var body: some View {
        ZStack {
            VisualEffectView(effect: UIBlurEffect(style: .dark))
            Color.white.opacity(0.1)
        }
        .cornerRadius(25)
        .overlay(
            RoundedRectangle(cornerRadius: 25)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.5), radius: 20, x: 0, y: 15)
    }
}

// MARK: - Game Over View
struct GameOverView: View {
    let score: Int
    let onRestart: () -> Void
    let onRespawn: () -> Void
    let onMainMenu: () -> Void
    let respawnsLeft: Int

    var body: some View {
        VStack(spacing: 20) {
            Text("Game Over")
                .font(.system(size: 50, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            
            Text("Final Score: \(score)")
                .font(.system(size: 30, design: .rounded))
                .foregroundColor(.white.opacity(0.8))

            Button(action: onRestart) {
                MenuButtonView(title: "Restart", iconName: "arrow.clockwise")
            }
            
            Button(action: onRespawn) {
                MenuButtonView(title: "Respawn (\(respawnsLeft) left)", iconName: "person.crop.circle.badge.plus", isDisabled: respawnsLeft <= 0)
            }
            .disabled(respawnsLeft <= 0)
            
            Button(action: onMainMenu) {
                MenuButtonView(title: "Main Menu", iconName: "house.fill")
            }
        }
        .padding(40)
        .background(ModalBackgroundView())
    }
}

// MARK: - New High Score View
struct NewHighScoreView: View {
    let score: Int
    let onSave: (String) -> Void
    
    @State private var playerName = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("New High Score!")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundColor(.yellow)
            
            Text("\(score)")
                .font(.system(size: 60, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            
            TextField("Enter Your Name", text: $playerName)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .padding()
            
            Button(action: {
                onSave(playerName.isEmpty ? "Player" : playerName)
            }) {
                MenuButtonView(title: "Save Score", iconName: "square.and.arrow.down")
            }
        }
        .padding(40)
        .background(ModalBackgroundView())
    }
}


// MARK: - High Score View
struct HighScoreView: View {
    @Environment(\.presentationMode) var presentationMode
    @State private var scores: [HighScore] = []

    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            StarfieldView().edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 20) {
                Text("High Scores")
                    .font(.largeTitle).fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.top)
                
                List {
                    ForEach(scores) { score in
                        HStack {
                            Text(score.playerName)
                                .font(.headline).foregroundColor(.white)
                            Spacer()
                            Text("\(score.score)")
                                .font(.headline).foregroundColor(.white.opacity(0.8))
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.05))
                }
                .listStyle(PlainListStyle())
                
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    MenuButtonView(title: "Back to Menu", iconName: "arrow.left")
                }
                .padding()
            }
        }
        .onAppear {
            scores = HighScoreManager.loadHighScores()
        }
        .navigationBarHidden(true)
    }
}

// MARK: - Placeholder Destination Views
struct CustomizeView: View {
    @Environment(\.presentationMode) var presentationMode
    @Binding var orbCount: Int
    
    @State private var selectedModel: JetModel = CustomizationManager.loadJetModel()
    @State private var selectedSkin: JetSkin = CustomizationManager.loadJetSkin()
    @State private var selectedLaserColor: LaserColor = CustomizationManager.loadLaserColor()
    
    @State private var unlockedModels: [JetModel] = CustomizationManager.loadUnlockedModels()
    @State private var unlockedSkins: [JetSkin] = CustomizationManager.loadUnlockedSkins()
    @State private var unlockedLaserColors: [LaserColor] = CustomizationManager.loadUnlockedLaserColors()
    
    @State private var selectedManeuver: JetManeuver? = CustomizationManager.loadSelectedManeuver()
    @State private var unlockedManeuvers: [JetManeuver] = CustomizationManager.loadUnlockedManeuvers()

    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            StarfieldView().edgesIgnoringSafeArea(.all)
            
            VStack {
                Text("Customize")
                    .font(.largeTitle).fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding()
                
                Text("Orbs: \(orbCount)")
                    .font(.title2).foregroundColor(.yellow)

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Jet Models
                        Text("Jet Model").font(.title).foregroundColor(.white)
                        ForEach(JetModel.allCases, id: \.self) { model in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(model.displayName)
                                        .font(.headline)
                                        .foregroundColor(.white) // Added this line
                                    Text(model.abilityDescription)
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.8))
                                }

                                Spacer()

                                if unlockedModels.contains(model) {
                                    Button(action: {
                                        selectedModel = model
                                        CustomizationManager.saveJetModel(model)
                                    }) {
                                        Text(selectedModel == model ? "Selected" : "Select")
                                    }
                                    .buttonStyle(.bordered)
                                    .disabled(selectedModel == model)
                                } else {
                                    PurchaseButton(cost: model.cost, orbs: orbCount) {
                                        CustomizationManager.purchaseModel(model, cost: model.cost)
                                        unlockedModels = CustomizationManager.loadUnlockedModels()
                                        orbCount = CustomizationManager.loadOrbCount()
                                    }
                                }
                            }
                        }
                        
                        // Jet Skins
                        Text("Skins").font(.title).foregroundColor(.white)
                        ForEach(JetSkin.allCases, id: \.self) { skin in
                             HStack {
                                Text(skin.rawValue)
                                    .foregroundColor(.white) // Added this line
                                Spacer()
                                if unlockedSkins.contains(skin) {
                                    Button(action: {
                                        selectedSkin = skin
                                        CustomizationManager.saveJetSkin(skin)
                                    }) {
                                        Text(selectedSkin == skin ? "Selected" : "Select")
                                    }
                                    .buttonStyle(.bordered)
                                } else {
                                    PurchaseButton(cost: 100, orbs: orbCount) {
                                        CustomizationManager.purchaseSkin(skin, cost: 100)
                                        unlockedSkins = CustomizationManager.loadUnlockedSkins()
                                        orbCount = CustomizationManager.loadOrbCount()
                                    }
                                }
                            }
                        }

                        // Laser Colors
                        Text("Laser Color").font(.title).foregroundColor(.white)
                        ForEach(LaserColor.allCases, id: \.self) { color in
                             HStack {
                                Text(color.rawValue)
                                    .foregroundColor(.white) // Added this line
                                Spacer()
                                if unlockedLaserColors.contains(color) {
                                    Button(action: {
                                        selectedLaserColor = color
                                        CustomizationManager.saveLaserColor(color)
                                    }) {
                                        Text(selectedLaserColor == color ? "Selected" : "Select")
                                    }
                                    .buttonStyle(.bordered)
                                } else {
                                    PurchaseButton(cost: 200, orbs: orbCount) {
                                        CustomizationManager.purchaseLaserColor(color, cost: 200)
                                        unlockedLaserColors = CustomizationManager.loadUnlockedLaserColors()
                                        orbCount = CustomizationManager.loadOrbCount()
                                    }
                                }
                            }
                        }
                        
                        // Jet Maneuvers
                        Text("Maneuvers").font(.title).foregroundColor(.white)
                        ForEach(JetManeuver.allCases, id: \.self) { maneuver in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(maneuver.displayName)
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    Text(maneuver.abilityDescription)
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.8))
                                }

                                Spacer()

                                if unlockedManeuvers.contains(maneuver) {
                                    Button(action: {
                                        selectedManeuver = maneuver
                                        CustomizationManager.saveSelectedManeuver(maneuver)
                                    }) {
                                        Text(selectedManeuver == maneuver ? "Selected" : "Select")
                                    }
                                    .buttonStyle(.bordered)
                                    .disabled(selectedManeuver == maneuver)
                                } else {
                                    PurchaseButton(cost: maneuver.cost, orbs: orbCount) {
                                        CustomizationManager.purchaseManeuver(maneuver)
                                        unlockedManeuvers = CustomizationManager.loadUnlockedManeuvers()
                                        orbCount = CustomizationManager.loadOrbCount()
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }
                
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    MenuButtonView(title: "Back to Menu", iconName: "arrow.left")
                }
                .padding()
            }
        }
        .navigationBarHidden(true)
    }
}

struct PurchaseButton: View {
    let cost: Int
    let orbs: Int
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text("Buy (\(cost) orbs)")
        }
        .buttonStyle(.borderedProminent)
        .disabled(orbs < cost)
    }
}

struct SettingsView: View {
    @Environment(\.presentationMode) var presentationMode
    
    @State private var musicVolume: Float = SettingsManager.loadMusicVolume()
    @State private var sfxVolume: Float = SettingsManager.loadSfxVolume()
    @State private var hapticsEnabled: Bool = SettingsManager.loadHaptics()
    
    @State private var showingResetAlert = false

    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            StarfieldView().edgesIgnoringSafeArea(.all).opacity(0.5)
            
            VStack {
                Text("Settings")
                    .font(.largeTitle).fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding()
                
                Form {
                    Section(header: Text("Audio").foregroundColor(.gray)) {
                        HStack {
                            Image(systemName: "music.note")
                            // FIX: Updated onChange closure
                            Slider(value: $musicVolume, in: 0...1)
                                .onChange(of: musicVolume) { _, newValue in
                                    SettingsManager.saveMusicVolume(newValue)
                                    AudioManager.shared.updateMusicVolume()  // Audiomanager slider
                                }
                        }
                        
                        HStack {
                            Image(systemName: "speaker.wave.2.fill")
                            // FIX: Updated onChange closure
                            Slider(value: $sfxVolume, in: 0...1)
                                .onChange(of: sfxVolume) { _, newValue in
                                    SettingsManager.saveSfxVolume(newValue)
                                }
                        }
                    }
                    
                    Section(header: Text("Feedback").foregroundColor(.gray)) {
                        // FIX: Updated onChange closure
                        Toggle(isOn: $hapticsEnabled) {
                            Text("Haptic Feedback")
                        }
                        .onChange(of: hapticsEnabled) { _, newValue in
                            SettingsManager.saveHaptics(enabled: newValue)
                        }
                    }
                    
                    Section(header: Text("Data Management").foregroundColor(.gray)) {
                        Button(action: {
                            showingResetAlert = true
                        }) {
                            Text("Reset All Progress")
                                .foregroundColor(.red)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    MenuButtonView(title: "Back to Menu", iconName: "arrow.left")
                }
                .padding()
            }
            .alert("Are you sure?", isPresented: $showingResetAlert) {
                Button("Reset", role: .destructive) {
                    SettingsManager.resetAllProgress()
                    // Optionally, you can dismiss the view or navigate to the main menu
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will erase all your high scores, orbs, and unlocked items. This action cannot be undone.")
            }
        }
        .navigationBarHidden(true)
    }
}

// MARK: - Starfield Helper
struct StarfieldView: UIViewRepresentable {
    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        let scene = SCNScene()
        
        let stars = SCNParticleSystem(); stars.particleImage = UIImage(systemName: "sparkle"); stars.birthRate = 200
        stars.particleSize = 0.05; stars.particleSizeVariation = 0.03; stars.particleLifeSpan = 10
        stars.particleLifeSpanVariation = 5
        stars.particleColorVariation = SCNVector4(0.3, 0.3, 0.6, 0.0)
        stars.particleColor = .white
        stars.emitterShape = SCNBox(width: 20, height: 20, length: 20, chamferRadius: 0)
        let starsNode = SCNNode(); starsNode.addParticleSystem(stars)
        scene.rootNode.addChildNode(starsNode)
        
        scnView.scene = scene
        scnView.backgroundColor = .black
        scnView.autoenablesDefaultLighting = true
        scnView.allowsCameraControl = true
        return scnView
    }
    
    func updateUIView(_ uiView: SCNView, context: Context) {}
}


// MARK: - Challenges and Badges View
struct ChallengesView: View {
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject var progressManager = ProgressManager.shared
    
    let columns = [
        GridItem(.adaptive(minimum: 100))
    ]
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            StarfieldView().edgesIgnoringSafeArea(.all).opacity(0.5)
            
            VStack {
                Text("Challenges & Badges")
                    .font(.largeTitle).fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding()
                
                // Daily Challenges Section
                VStack {
                    Text("Daily Challenges")
                        .font(.title2).bold().foregroundColor(.yellow)
                    ForEach(progressManager.dailyChallenges) { challenge in
                        VStack(alignment: .leading) {
                            Text(challenge.description)
                                .foregroundColor(.white)
                            ProgressView(value: challenge.progress, total: challenge.goal)
                                .tint(challenge.isCompleted ? .green : .blue)
                            Text("\(Int(challenge.progress)) / \(Int(challenge.goal))")
                                .font(.caption).foregroundColor(.white.opacity(0.8))
                        }
                        .padding(.vertical, 5)
                    }
                }
                .padding()
                .background(Color.white.opacity(0.1))
                .cornerRadius(15)
                
                // Badges Section
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(progressManager.badges) { badge in
                            VStack {
                                Image(systemName: badge.id.iconName)
                                    .font(.largeTitle)
                                    .foregroundColor(badge.isCompleted ? .yellow : .gray)
                                Text(badge.id.title)
                                    .font(.headline)
                                    .foregroundColor(badge.isCompleted ? .white : .gray)
                                Text(badge.id.description)
                                    .font(.caption)
                                    .multilineTextAlignment(.center)
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .padding()
                }
                
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    MenuButtonView(title: "Back to Menu", iconName: "arrow.left")
                }
                .padding()
            }
        }
        .navigationBarHidden(true)
    }
}
    
// MARK: - Badge Unlocked View
struct BadgeUnlockedView: View {
    let badge: BadgeType
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Badge Unlocked!")
                .font(.system(size: 40, weight: .heavy, design: .rounded))
                .foregroundColor(.yellow)
            
            Image(systemName: badge.iconName)
                .font(.system(size: 80))
                .foregroundColor(.yellow)
            
            Text(badge.title)
                .font(.system(size: 30, design: .rounded))
                .foregroundColor(.white)
            
            Text("Reward: \(badge.reward) Orbs")
                .font(.title2)
                .foregroundColor(.white.opacity(0.8))
        }
        .padding(40)
        .background(ModalBackgroundView())
        .transition(.scale.combined(with: .opacity))
    }
}
