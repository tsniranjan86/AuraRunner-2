//
//  GameScene.swift
//  Aura Runner
//

import SceneKit
import UIKit
import Combine

enum GameState {
    case running, bossBattle
}

enum PowerUpType: String {
    case points, screenClear, health, freeze, shield, rapidFire, orbAttractor
}

class GameScene: SCNScene, SCNSceneRendererDelegate, SCNPhysicsContactDelegate, ObservableObject {
    
    @Published var score = 0
    @Published var playerHealth = 3
    @Published var currentLevel = 1
    @Published var isBossActive = false
    @Published var bossHealthPercentage: Float = 0.0
    @Published var respawnsLeft = 3
    
    let gameOverPublisher = PassthroughSubject<Void, Never>()
    let newHighScorePublisher = PassthroughSubject<Void, Never>()
    let levelUpPublisher = PassthroughSubject<Void, Never>()

    private var playerNode: SCNNode!
    private var cameraNode: SCNNode!
    private var smokeNode: SCNNode?
    private var shieldNode: SCNNode?
    private var bossNode: SCNNode?
    
    // --- Start of New Code for Vshaped lanes---
    //private let laneCount = 5 // We now have 5 lanes
    //private var currentLane = 2 // Start in the middle lane (0, 1, 2, 3, 4)
    //private let laneWidth: Float = 2.5
    //private let laneHeight: Float = 1 // How high the outer lanes are
    private var playerSpeed: Float { 8.5 + Float(currentLevel - 1) * 1.5 }
    private let laneCount = 5
    private var currentLane = 2 // Start in the middle lane (0, 1, 2, 3, 4)
    private let laneWidth: Float = 3.0
    private let tiltAngle: CGFloat = .pi / 8 // The max tilt angle for the jet
    private let laneHeightMultiplier: Float = 0.6 // Controls the height of the outer lanes
    // --- End of New Code ---
    
    private var isShielded = false
    private var isInvincible = false // Added to make sure only one heart is lost when a crash happens
    private var isRapidFireActive = false
    private var gameState: GameState = .running
    private var maxBossHealth = 0
    private var currentBossHealth = 0
    private var laserHits = 0
    
    private var lastPowerUpSpawnTime: TimeInterval = 0
/*
    private var playerSpeed: Float {
        var baseSpeed: Float = 8.5
        let selectedModel = CustomizationManager.loadJetModel()
        if selectedModel == .interceptor || selectedModel == .f3 {
            baseSpeed += 1.5 // Speed boost for interceptor and F3
        }
        return baseSpeed + Float(currentLevel - 1) * 1.5
    }
 */
    //private var currentLane: Int = 0
    //private let laneWidth: Float = 3.0
    private var isGamePlaying = true
    
    private var activeFloorSegments: [SCNNode] = []
    private var activeObstacles: [SCNNode] = []
    private var activeAuras: [SCNNode] = []
    private var activePowerUps: [SCNNode] = []
    private var activePlayerLasers: [SCNNode] = []
    private var activeEnemyLasers: [SCNNode] = []
    //BBs
    //private var activeBillboards: [SCNNode] = []
    
    private let floorSegmentLength: Float = 50.0
    private var lastFloorSegmentZPosition: Float = 0.0
    private var isOrbAttractorActive = false   // for the orb Attractor
    private var didRespawnThisRun = false // Added for Survivor

    
    override init() {
        super.init()
        if CustomizationManager.loadJetModel() == .goliath {
            playerHealth = 4
        }
        rootNode.childNodes.forEach { $0.removeFromParentNode() }
        physicsWorld.contactDelegate = self
        setupBackground()
        setupCamera()
        setupLighting()
        setupPlayer()
        setupInitialFloor()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Game Loop
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if !isGamePlaying { return }

        // --- Start of New Code ---
        // Calculate the target position based on the current lane
        let laneFloat = Float(currentLane)
        let centerLane = Float(laneCount / 2)
        
        let targetX = (laneFloat - centerLane) * laneWidth
        let targetY = abs(laneFloat - centerLane) * laneHeightMultiplier + 0.5
        
        // Smoothly move the player to the target position
        playerNode.position.x += (targetX - playerNode.position.x) * 0.1
        playerNode.position.y += (targetY - playerNode.position.y) * 0.1
        
        // Smoothly tilt the player based on the lane
        // --- Start of Corrected Code ---
        // FIX: The tilt calculation was inverted. This corrects the banking direction.
        let targetZRotation = (laneFloat - centerLane) * Float(tiltAngle)
        playerNode.eulerAngles.z += (targetZRotation - playerNode.eulerAngles.z) * 0.1
        // --- End of Corrected Code ---
        
        // Move the world forward
        playerNode.position.z -= playerSpeed * Float(1.0 / 60.0)
        cameraNode.position = playerNode.position
        cameraNode.position.z += 15
        cameraNode.position.y += 3 // Raise the camera slightly to get a better view
        // --- End of New Code ---
        // --- Start of New Code  for orbAttractor---
        if isOrbAttractorActive {
            for aura in activeAuras {
                let moveAction = SCNAction.move(to: playerNode.position, duration: 0.5)
                aura.runAction(moveAction)
            }
        }
        
        if gameState == .running {
            playerNode.position.z -= playerSpeed * Float(1.0 / 60.0)
            cameraNode.position.z = playerNode.position.z + 15
        }
        
        if gameState == .bossBattle {
            for powerUp in activePowerUps {
                powerUp.position.z += playerSpeed * Float(1.0 / 60.0)
            }
            if time > lastPowerUpSpawnTime + 5.0 {
                spawnBossBattlePowerUp()
                lastPowerUpSpawnTime = time
            }
        }
        
        manageWorldGeneration()
    }
    
    // MARK: - Physics Contact Delegate
    func physicsWorld(_ world: SCNPhysicsWorld, didBegin contact: SCNPhysicsContact) {
        guard let physicsBodyA = contact.nodeA.physicsBody, let physicsBodyB = contact.nodeB.physicsBody else { return }
        let contactMask = physicsBodyA.categoryBitMask | physicsBodyB.categoryBitMask

        switch contactMask {
        case PhysicsCategory.player | PhysicsCategory.obstacle:
            let obstacleNode = (physicsBodyA.categoryBitMask == PhysicsCategory.obstacle) ? contact.nodeA : contact.nodeB
            handlePlayerHit(isCrash: true, nodeToDestroy: obstacleNode)
        case PhysicsCategory.player | PhysicsCategory.boss:
             handlePlayerHit(isCrash: true)
        case PhysicsCategory.player | PhysicsCategory.enemyLaser:
            let laserNode = (physicsBodyA.categoryBitMask == PhysicsCategory.enemyLaser) ? contact.nodeA : contact.nodeB
            laserNode.removeFromParentNode()
            handlePlayerHit(isCrash: false)
        case PhysicsCategory.player | PhysicsCategory.aura:
            let auraNode = (physicsBodyA.categoryBitMask == PhysicsCategory.aura) ? contact.nodeA : contact.nodeB
            collectAura(auraNode)
        case PhysicsCategory.player | PhysicsCategory.powerUp:
            let powerUpNode = (physicsBodyA.categoryBitMask == PhysicsCategory.powerUp) ? contact.nodeA : contact.nodeB
            collectPowerUp(powerUpNode)
        case PhysicsCategory.playerLaser | PhysicsCategory.obstacle:
            let obstacleNode = (physicsBodyA.categoryBitMask == PhysicsCategory.obstacle) ? contact.nodeA : contact.nodeB
            let laserNode = (physicsBodyA.categoryBitMask == PhysicsCategory.playerLaser) ? contact.nodeA : contact.nodeB
            laserHitObstacle(laser: laserNode, obstacle: obstacleNode)
        case PhysicsCategory.playerLaser | PhysicsCategory.boss:
            let laserNode = (physicsBodyA.categoryBitMask == PhysicsCategory.playerLaser) ? contact.nodeA : contact.nodeB
            laserHitBoss(laser: laserNode)
        default:
            break
        }
    }
    
    // MARK: - Game State & Player Damage
    // --- Start of Corrected Code ---
    private func handlePlayerHit(isCrash: Bool, nodeToDestroy: SCNNode? = nil) {
        guard isGamePlaying, !isShielded, !isInvincible else { return }

        // Make the player invincible for a short time to prevent multiple hits
        isInvincible = true
        let waitAction = SCNAction.wait(duration: 0.5)
        let makeVulnerableAction = SCNAction.run { [weak self] _ in
            self?.isInvincible = false
        }
        playerNode.runAction(SCNAction.sequence([waitAction, makeVulnerableAction]))

        if let node = nodeToDestroy {
            createExplosion(at: node.position)
            node.removeFromParentNode()
        }

        if isCrash {
            // Direct collision: lose one heart immediately.
            DispatchQueue.main.async {
                self.playerHealth = max(0, self.playerHealth - 1)
                self.updateSmokeEffect()
                if self.playerHealth <= 0 {
                    self.gameOver()
                }
            }
        } else {
            // Laser hit: accumulate hits, lose a heart after 3 hits.
            laserHits += 1
            if laserHits >= 3 {
                laserHits = 0
                DispatchQueue.main.async {
                    self.playerHealth = max(0, self.playerHealth - 1)
                    self.updateSmokeEffect()
                    if self.playerHealth <= 0 {
                        self.gameOver()
                    }
                }
            }
        }
    }
    
    private func updateSmokeEffect() {
        if smokeNode == nil {
            smokeNode = createSmokeEffect()
            playerNode.addChildNode(smokeNode!)
        }
        let smokeBirthRate = CGFloat(150 * (3 - self.playerHealth))
        self.smokeNode?.particleSystems?.first?.birthRate = smokeBirthRate
    }
    // --- End of Corrected Code ---

    private func gameOver() {
        guard isGamePlaying else { return }
        isGamePlaying = false
        createExplosion(at: playerNode.position)
        playerNode.runAction(SCNAction.fadeOut(duration: 0.1))
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            if self.respawnsLeft > 0 {
                self.gameOverPublisher.send()
            } else if HighScoreManager.isHighScore(self.score) {
                self.newHighScorePublisher.send()
            } else {
                self.gameOverPublisher.send()
            }
        }
    }
    
    private func laserHitBoss(laser: SCNNode) {
        laser.removeFromParentNode()
        currentBossHealth -= 1
        DispatchQueue.main.async {
            self.bossHealthPercentage = Float(self.currentBossHealth) / Float(self.maxBossHealth)
        }
        
        if currentBossHealth <= 0 {
            defeatBoss()
        }
    }

    private func defeatBoss() {
        guard let boss = bossNode else { return }
        createExplosion(at: boss.position)
        boss.removeFromParentNode()
        bossNode = nil
        
        updateScore(by: 100 * currentLevel, isBossBonus: true)
        ProgressManager.shared.bossDefeated()
        
        DispatchQueue.main.async {
            self.currentLevel += 1
            self.levelUpPublisher.send()
            self.isBossActive = false
        }
        gameState = .running
    }
    
    private func laserHitObstacle(laser: SCNNode, obstacle: SCNNode) {
        createExplosion(at: obstacle.position)
        laser.removeFromParentNode()
        obstacle.removeFromParentNode()
        updateScore(by: currentLevel * 10)
        ProgressManager.shared.enemyDestroyed()
    }

    func restartGame() {
        didRespawnThisRun = false //Added for Survivor
        DispatchQueue.main.async {
            self.score = 0
            if CustomizationManager.loadJetModel() == .goliath {
                self.playerHealth = 4
            } else {
                self.playerHealth = 3
            }
            self.currentLevel = 1
            self.respawnsLeft = 3
        }
        currentLane = 2
        lastFloorSegmentZPosition = 0
        
        rootNode.childNodes.forEach { node in
            if node.name != "player" && node.name != "camera" {
                node.removeFromParentNode()
            }
        }
        
        activeFloorSegments.removeAll()
        activeObstacles.removeAll()
        activeAuras.removeAll()
        activePowerUps.removeAll()
        activePlayerLasers.removeAll()
        activeEnemyLasers.removeAll()
        //BBs
        //activeBillboards.removeAll()
        
        smokeNode?.removeFromParentNode(); smokeNode = nil
        shieldNode?.removeFromParentNode(); shieldNode = nil
        isShielded = false
        isInvincible = false
        isRapidFireActive = false
        playerNode.removeAction(forKey: "rapidFireTimer")
        bossNode = nil
        isBossActive = false
        gameState = .running

        playerNode.position = SCNVector3(x: 0, y: 0.5, z: 0)
        playerNode.opacity = 1.0
        playerNode.eulerAngles = SCNVector3(0, 0, 0)
        
        setupInitialFloor()
        isGamePlaying = true
    }
    
    func respawnPlayer() {
        didRespawnThisRun = true
        guard respawnsLeft > 0 else { return }
        DispatchQueue.main.async {
            self.respawnsLeft -= 1
            self.playerHealth = 3
            self.laserHits = 0
        }
        
        playerNode.position.z += 10
        playerNode.opacity = 1.0
        playerNode.runAction(SCNAction.fadeIn(duration: 0.5))
        isGamePlaying = true
        smokeNode?.particleSystems?.first?.birthRate = 0
    }

    // MARK: - Collectibles and Power-ups
    private func collectAura(_ auraNode: SCNNode) {
        AudioManager.shared.playSoundEffect(filename: "orb.mp3") // Re-use the powerup sound. TBD
        guard auraNode.parent != nil else { return }
        updateScore(by: currentLevel)
        CustomizationManager.addOrbs(1)
        ProgressManager.shared.orbCollected() 
        
        let collectAction = SCNAction.sequence([
            SCNAction.scale(to: 1.5, duration: 0.1),
            SCNAction.fadeOpacity(to: 0, duration: 0.1),
            SCNAction.removeFromParentNode()
        ])
        auraNode.runAction(collectAction)
    }
    
    private func collectPowerUp(_ powerUpNode: SCNNode) {
        AudioManager.shared.playSoundEffect(filename: "powerup.mp3")
        guard powerUpNode.parent != nil, let typeName = powerUpNode.name, let type = PowerUpType(rawValue: typeName) else { return }
        
        switch type {
        case .points:
            updateScore(by: 20)
        case .screenClear:
            let obstaclesToDestroy = activeObstacles
            activeObstacles.removeAll()
            for obstacle in obstaclesToDestroy {
                createExplosion(at: obstacle.position)
                obstacle.removeFromParentNode()
                updateScore(by: currentLevel * 10)
            }
        case .health:
            DispatchQueue.main.async {
                self.playerHealth = min(3, self.playerHealth + 1)
                let smokeBirthRate = CGFloat(150 * (3 - self.playerHealth))
                self.smokeNode?.particleSystems?.first?.birthRate = smokeBirthRate
            }
        case .shield:
            guard !isShielded else { break }
            isShielded = true
            shieldNode = SCNNode(geometry: SCNSphere(radius: 1.8))
            shieldNode!.geometry?.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.3)
            let brandNode = createBrandTextNode(brand: "Titan Shields")
            brandNode.position.y = 1.2
            shieldNode!.addChildNode(brandNode)
            playerNode.addChildNode(shieldNode!)
            
            let waitAction = SCNAction.wait(duration: 10.0)
            let fadeOutAction = SCNAction.fadeOut(duration: 0.5)
            let removeAction = SCNAction.removeFromParentNode()
            let sequence = SCNAction.sequence([waitAction, fadeOutAction, removeAction])
            shieldNode?.runAction(sequence) {
                self.isShielded = false
                self.shieldNode = nil
            }
            
        case .freeze:
            let allEnemies = activeObstacles + activeEnemyLasers
            allEnemies.forEach { $0.isPaused = true }
            
            let unfreezeAction = SCNAction.run { _ in
                allEnemies.forEach { $0.isPaused = false }
            }
            let sequence = SCNAction.sequence([SCNAction.wait(duration: 10.0), unfreezeAction])
            rootNode.runAction(sequence)
        
        case .rapidFire:
            playerNode.removeAction(forKey: "rapidFireTimer")
            isRapidFireActive = true
            
            let waitAction = SCNAction.wait(duration: 10.0)
            let endRapidFireAction = SCNAction.run { [weak self] _ in
                self?.isRapidFireActive = false
            }
            playerNode.runAction(.sequence([waitAction, endRapidFireAction]), forKey: "rapidFireTimer")
        
        // --- Start of New Code for orbAttractor---
        case .orbAttractor:
            isOrbAttractorActive = true
            let waitAction = SCNAction.wait(duration: 10.0) // Power-up lasts for 10 seconds
            let endAction = SCNAction.run { [weak self] _ in
                self?.isOrbAttractorActive = false
            }
            rootNode.runAction(.sequence([waitAction, endAction]))
        }
        
        powerUpNode.removeFromParentNode()
    }
    
    private func scoreThresholdForNextLevel() -> Int {
        switch currentLevel {
        case 1: return 100
        case 2: return 300
        default: return 300 + (currentLevel - 2) * 750
        }
    }

    private func updateScore(by points: Int, isBossBonus: Bool = false) {
        DispatchQueue.main.async {
            if self.gameState == .running && !isBossBonus {
                let scoreNeeded = self.scoreThresholdForNextLevel()
                let previousScore = self.score
                self.score += points
                ProgressManager.shared.scoreUpdated(newScore: self.score)
                
                if previousScore < scoreNeeded && self.score >= scoreNeeded {
                    if self.currentLevel % 2 == 0 {
                        self.startBossBattle()
                    } else {
                        self.currentLevel += 1
                        //Added for Survivor
                        if !self.didRespawnThisRun {
                            ProgressManager.shared.survivorLevelReached(self.currentLevel)
                        }
                        //
                        self.levelUpPublisher.send()
                    }
                }
            } else {
                self.score += points
            }
        }
    }

    private func startBossBattle() {
        gameState = .bossBattle
        maxBossHealth = 10 * currentLevel
        currentBossHealth = maxBossHealth
        
        if currentLevel >= 3 {
            bossNode = createEliteBossNode(level: currentLevel)
            addBossMovement(to: bossNode!)
        } else {
            bossNode = createBossNode(level: currentLevel)
            addBossMovement(to: bossNode!)
        }
        
        // ... (rest of the function remains the same, starting from the 'bossNode!.position' line)
        bossNode!.position = SCNVector3(x: 0, y: 0.5, z: playerNode.position.z - 40)
        rootNode.addChildNode(bossNode!)
        
        let waitAction = SCNAction.wait(duration: 2.0 - Double(currentLevel) * 0.2)
        let shootAction = SCNAction.run { [weak self] _ in
            guard let self = self, let boss = self.bossNode else { return }
            self.fireEnemyLaser(from: boss)
        }
        bossNode?.runAction(.repeatForever(.sequence([waitAction, shootAction])))
        
        DispatchQueue.main.async {
            self.isBossActive = true
            self.bossHealthPercentage = 1.0
        }
    }

    // MARK: - Procedural Generation & Cleanup
    private func manageWorldGeneration() {
        if gameState == .running && playerNode.position.z < lastFloorSegmentZPosition + floorSegmentLength { spawnFloorSegment() }
        cleanup(nodes: &activeFloorSegments)
        cleanup(nodes: &activeObstacles)
        cleanup(nodes: &activeAuras)
        cleanup(nodes: &activePowerUps)
        cleanup(nodes: &activePlayerLasers)
        cleanup(nodes: &activeEnemyLasers)
        //BBs
        //cleanup(nodes: &activeBillboards)
    }
    
    private func cleanup<T: SCNNode>(nodes: inout [T]) {
        if let first = nodes.first, first.presentation.worldPosition.z > playerNode.presentation.worldPosition.z + 50 {
            first.removeFromParentNode()
            nodes.removeFirst()
        }
    }

    private func spawnFloorSegment() {
        let floorGeometry = SCNPlane(width: 12, height: CGFloat(floorSegmentLength))
        let material = SCNMaterial(); material.diffuse.contents = UIColor.black.withAlphaComponent(0.8)
        floorGeometry.materials = [material]
        let floorNode = SCNNode(geometry: floorGeometry); floorNode.position = SCNVector3(x: 0, y: -0.5, z: lastFloorSegmentZPosition)
        floorNode.eulerAngles.x = -.pi / 2
        rootNode.addChildNode(floorNode)
        activeFloorSegments.append(floorNode)
        spawnObstacles(on: floorNode)
        spawnAuras(on: floorNode)
        spawnPowerUp(on: floorNode)
        //BBs
        //spawnBillboard(on: floorNode)
        lastFloorSegmentZPosition -= floorSegmentLength
    }
    
    private func spawnObstacles(on floorNode: SCNNode) {
        guard gameState == .running else { return }
        let numberOfSpawns = min(5, 2 + currentLevel)
        for _ in 1...numberOfSpawns {
            if Int.random(in: 1...3) == 1 {
                let obstacleNode: SCNNode
                if currentLevel >= 3 && Bool.random() { // 50% chance for elite enemy from level 3
                    obstacleNode = createEliteEnemyJetNode()
                    addMovement(to: obstacleNode)
                } else {
                    obstacleNode = createEnemyJetNode()
                }
                
                let lane = [-1, 0, 1].randomElement()!
                obstacleNode.position = SCNVector3(x: Float(lane) * laneWidth, y: 0.5, z: floorNode.position.z - (Float.random(in: 5...45)))
                let physicsShape = SCNPhysicsShape(geometry: SCNBox(width: 2.8, height: 1.0, length: 2.5, chamferRadius: 0.0), options: nil)
                let physicsBody = SCNPhysicsBody(type: .static, shape: physicsShape)
                physicsBody.categoryBitMask = PhysicsCategory.obstacle
                physicsBody.contactTestBitMask = PhysicsCategory.player | PhysicsCategory.playerLaser
                obstacleNode.physicsBody = physicsBody
                
                var waitDuration = max(1.0, 2.5 - Double(currentLevel) * 0.5)
                if CustomizationManager.loadJetModel() == .stealth {
                    waitDuration *= 1.5 // Enemies take 50% longer to fire
                }

                let waitAction = SCNAction.wait(duration: waitDuration, withRange: 1.0)
                let shootAction = SCNAction.run { [weak self, weak obstacleNode] _ in
                    guard let self = self, let node = obstacleNode else { return }
                    self.fireEnemyLaser(from: node)
                }
                obstacleNode.runAction(SCNAction.repeatForever(SCNAction.sequence([waitAction, shootAction])))
                rootNode.addChildNode(obstacleNode)
                activeObstacles.append(obstacleNode)
            }
        }
    }

    private func spawnAuras(on floorNode: SCNNode) {
        guard gameState == .running else { return }
        for _ in 1...3 {
            // --- Start of Corrected Code ---
            // Replace the old sphere creation with our new, stylish aura node
            let auraNode = createAuraNode()
            // --- End of Corrected Code ---
            
            let lane = [-1, 0, 1].randomElement()!
            auraNode.position = SCNVector3(x: Float(lane) * laneWidth, y: 0.5, z: floorNode.position.z - Float.random(in: 0...floorSegmentLength))
            
            // Use a larger physics shape to make it easier to collect
            let physicsShape = SCNPhysicsShape(geometry: SCNSphere(radius: 0.8), options: nil)
            let physicsBody = SCNPhysicsBody(type: .kinematic, shape: physicsShape)
            physicsBody.categoryBitMask = PhysicsCategory.aura
            physicsBody.contactTestBitMask = PhysicsCategory.player
            auraNode.physicsBody = physicsBody
            
            rootNode.addChildNode(auraNode); activeAuras.append(auraNode)
        }
    }
    
    private func spawnPowerUp(on floorNode: SCNNode) {
        if gameState == .running && Int.random(in: 1...100) <= 15 {
            //let powerUpTypes: [PowerUpType] = [.points, .screenClear, .health, .shield, .freeze, .rapidFire]
            let powerUpTypes: [PowerUpType] = [.points, .screenClear, .health, .shield, .freeze, .rapidFire, .orbAttractor]
            let type = powerUpTypes.randomElement()!
            let powerUpNode = createPowerUpNode(type: type)
            
            let lane = [-1, 0, 1].randomElement()!
            powerUpNode.position = SCNVector3(x: Float(lane) * laneWidth, y: 1.0, z: floorNode.position.z - Float.random(in: 10...40))
            
            let physicsBody = SCNPhysicsBody(type: .kinematic, shape: SCNPhysicsShape(geometry: SCNSphere(radius: 0.8), options: nil))
            // In both spawnPowerUp and spawnBossBattlePowerUp functions

            physicsBody.categoryBitMask = PhysicsCategory.powerUp
            physicsBody.contactTestBitMask = PhysicsCategory.player
            powerUpNode.physicsBody = physicsBody
            
            rootNode.addChildNode(powerUpNode)
            activePowerUps.append(powerUpNode)
        }
    }
    
    private func spawnBossBattlePowerUp() {
        if Int.random(in: 1...100) <= 25 { // Higher chance during boss battle
            //let powerUpTypes: [PowerUpType] = [.points, .screenClear, .health, .shield, .freeze, .rapidFire]
            // In both spawnPowerUp and spawnBossBattlePowerUp functions
            let powerUpTypes: [PowerUpType] = [.points, .screenClear, .health, .shield, .freeze, .rapidFire, .orbAttractor]
            let type = powerUpTypes.randomElement()!
            let powerUpNode = createPowerUpNode(type: type)
            
            let lane = [-1, 0, 1].randomElement()!
            powerUpNode.position = SCNVector3(x: Float(lane) * laneWidth, y: 1.0, z: playerNode.position.z - 60)
            
            let physicsBody = SCNPhysicsBody(type: .kinematic, shape: SCNPhysicsShape(geometry: SCNSphere(radius: 0.8), options: nil))

            physicsBody.categoryBitMask = PhysicsCategory.powerUp
            physicsBody.contactTestBitMask = PhysicsCategory.player
            powerUpNode.physicsBody = physicsBody
            
            rootNode.addChildNode(powerUpNode)
            activePowerUps.append(powerUpNode)
        }
    }

/* BBs
    private func spawnBillboard(on floorNode: SCNNode) {
        if Int.random(in: 1...4) == 1 { // 25% chance to spawn a billboard
            let billboardNode = createBillboardNode()
            let side: Float = Bool.random() ? -15 : 15 // Left or right side
            billboardNode.position = SCNVector3(x: side, y: 5, z: floorNode.position.z - (floorSegmentLength / 2))
            
            rootNode.addChildNode(billboardNode)
            activeBillboards.append(billboardNode)
        }
    }
 */
    
    private func setupInitialFloor() { for _ in 0..<4 { spawnFloorSegment() } }
    
    // MARK: - Shooting & Effects
    func firePlayerLaser() {
        AudioManager.shared.playSoundEffect(filename: "laser_fire.mp3")
        guard isGamePlaying else { return }

        let selectedModel = CustomizationManager.loadJetModel()
        let isF3 = selectedModel == .f3

        let fireAction = SCNAction.run { [weak self] _ in
            guard let self = self else { return }
            
            if isF3 {
                // Triple shot for F3
                self.spawnSinglePlayerLaser(at: self.playerNode.presentation.position) // Center
                self.spawnSinglePlayerLaser(at: self.playerNode.presentation.position, offset: SCNVector3(-1.5, 0, 0)) // Left wing
                self.spawnSinglePlayerLaser(at: self.playerNode.presentation.position, offset: SCNVector3(1.5, 0, 0))  // Right wing
            } else {
                // Standard single shot
                self.spawnSinglePlayerLaser(at: self.playerNode.presentation.position)
            }
        }

        if isRapidFireActive {
            // Run the fire action multiple times for rapid fire
            for i in 0..<3 {
                let waitAction = SCNAction.wait(duration: TimeInterval(i) * 0.1)
                playerNode.runAction(.sequence([waitAction, fireAction]))
            }
        } else {
            // Run the fire action once
            playerNode.runAction(fireAction)
        }
    }
    
    private func spawnSinglePlayerLaser(at position: SCNVector3, offset: SCNVector3 = .init()) {
        let laser = SCNNode(geometry: SCNCapsule(capRadius: 0.05, height: 1.0))
        laser.geometry?.firstMaterial?.diffuse.contents = CustomizationManager.loadLaserColor().color
        laser.geometry?.firstMaterial?.emission.contents = CustomizationManager.loadLaserColor().color
        laser.eulerAngles.x = .pi / 2
        laser.position = SCNVector3(position.x + offset.x, 0.5, position.z + offset.z)
        
        let physicsBody = SCNPhysicsBody(type: .kinematic, shape: nil)
        physicsBody.categoryBitMask = PhysicsCategory.playerLaser
        physicsBody.contactTestBitMask = PhysicsCategory.obstacle | PhysicsCategory.boss
        laser.physicsBody = physicsBody
        
        let moveAction = SCNAction.moveBy(x: 0, y: 0, z: -100, duration: 2)
        let removeAction = SCNAction.removeFromParentNode()
        laser.runAction(.sequence([moveAction, removeAction]))
        
        rootNode.addChildNode(laser)
        activePlayerLasers.append(laser)
    }

    private func fireEnemyLaser(from enemyNode: SCNNode) {
        guard isGamePlaying, enemyNode.parent != nil else { return }

        let laser = SCNNode(geometry: SCNCapsule(capRadius: 0.05, height: 1.0))
        laser.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        laser.geometry?.firstMaterial?.emission.contents = UIColor.red
        laser.eulerAngles.x = .pi / 2
        
        var startPosition = enemyNode.position
        if enemyNode.name == "boss" {
            startPosition.y = playerNode.position.y
        }
        laser.position = startPosition
        
        let physicsBody = SCNPhysicsBody(type: .kinematic, shape: nil)
        physicsBody.categoryBitMask = PhysicsCategory.enemyLaser
        physicsBody.contactTestBitMask = PhysicsCategory.player
        laser.physicsBody = physicsBody

        let moveAction = SCNAction.moveBy(x: 0, y: 0, z: 100, duration: 3)
        let removeAction = SCNAction.removeFromParentNode()
        laser.runAction(.sequence([moveAction, removeAction]))

        rootNode.addChildNode(laser)
        activeEnemyLasers.append(laser)
    }
    
    private func createExplosion(at position: SCNVector3) {
        AudioManager.shared.playSoundEffect(filename: "explosion.mp3")
        let explosion = SCNParticleSystem(named: "Explosion.scnp", inDirectory: nil) ?? SCNParticleSystem()
        explosion.particleImage = UIImage(systemName: "sparkle")
        explosion.birthRate = 5000; explosion.particleLifeSpan = 0.2; explosion.particleLifeSpanVariation = 0.1
        explosion.particleSize = 0.5; explosion.particleSizeVariation = 0.3; explosion.particleColor = .orange
        explosion.particleColorVariation = SCNVector4(0.3, 0.3, 0.3, 0.2); explosion.emitterShape = SCNSphere(radius: 0.5)
        explosion.birthLocation = .surface; explosion.particleVelocity = 10; explosion.isAffectedByGravity = false
        
        let explosionNode = SCNNode(); explosionNode.position = position
        explosionNode.addParticleSystem(explosion)
        rootNode.addChildNode(explosionNode)
    }
    
    private func createSmokeEffect() -> SCNNode {
        let smoke = SCNParticleSystem()
        smoke.particleImage = UIImage(systemName: "cloud.fill")
        smoke.birthRate = 0
        smoke.particleSize = 0.8
        smoke.particleSizeVariation = 0.4
        smoke.particleColor = UIColor.lightGray.withAlphaComponent(0.4)
        smoke.particleLifeSpan = 2.5
        smoke.spreadingAngle = 60
        smoke.particleVelocity = 1.0
        
        let smokeNode = SCNNode()
        smokeNode.addParticleSystem(smoke)
        smokeNode.position = SCNVector3(0, 0, -1.5)
        return smokeNode
    }

    func swipeLeft() {
        if !isGamePlaying { return }
        if currentLane > 0 {
            currentLane -= 1
        }
    }

    func swipeRight() {
        if !isGamePlaying { return }
        if currentLane < laneCount - 1 {
            currentLane += 1
        }
    }

    // For Boss movement. Makes sure that the Boss does not crossover
    private func addBossMovement(to bossNode: SCNNode) {
        let baseHeight: Float = 0.5 // The standard flight height for the boss

        let moveSide = SCNAction.run { (node) in
            let lane = [-1, 0, 1].randomElement()!
            let moveAction = SCNAction.move(to: SCNVector3(x: Float(lane) * self.laneWidth, y: baseHeight, z: node.presentation.position.z), duration: 1.0)
            node.runAction(moveAction)
        }

        let jump = SCNAction.run { (node) in
            let jumpUp = SCNAction.moveBy(x: 0, y: 2, z: 0, duration: 0.4)
            jumpUp.timingMode = .easeOut
            let jumpDown = SCNAction.moveBy(x: 0, y: -2, z: 0, duration: 0.5)
            jumpDown.timingMode = .easeIn
            node.runAction(SCNAction.sequence([jumpUp, jumpDown]))
        }

        let moveForwardAndBack = SCNAction.run { [weak self] (node) in
            guard let self = self else { return }
            let distance = self.playerNode.presentation.position.z - node.presentation.position.z
            
            // --- Start of Corrected Code ---
            // FIX: The boss is now locked into a strict 30-40 unit combat zone.
            let targetZ: Float
            let combatZoneCenter = self.playerNode.presentation.position.z - 35

            if distance > 40 {
                // If the boss is too far, immediately move it to the center of the zone.
                targetZ = combatZoneCenter
            } else if distance < 30 {
                // If the boss is too close, immediately move it back.
                targetZ = combatZoneCenter
            } else {
                // If it's in the zone, stay put on the Z-axis for this action.
                targetZ = node.presentation.position.z
            }
            // --- End of Corrected Code ---
            
            let moveAction = SCNAction.move(to: SCNVector3(x: node.presentation.position.x, y: baseHeight, z: targetZ), duration: 1.0) // Faster correction
            node.runAction(moveAction)
        }
        
        let wait = SCNAction.wait(duration: TimeInterval.random(in: 0.8...1.5))
        let chooseMove = SCNAction.run { (node) in
            let randomChoice = Int.random(in: 1...3)
            if randomChoice == 1 {
                node.runAction(moveSide)
            } else if randomChoice == 2 {
                node.runAction(jump)
            } else {
                node.runAction(moveForwardAndBack)
            }
        }
        
        bossNode.runAction(SCNAction.repeatForever(SCNAction.sequence([wait, chooseMove])))
    }
/*
    // MARK: - Swipe Controls & Player Model
    func swipeLeft() {
        if !isGamePlaying || currentLane <= -1 { return }
        currentLane = max(0, currentLane - 1)

        animateControlSurfaces(roll: .pi / 8, yaw: -.pi / 10) // Animate surfaces

        let moveAction = SCNAction.moveBy(x: CGFloat(-laneWidth), y: 0, z: 0, duration: 0.2)
        let rollAction = SCNAction.rotateBy(x: 0, y: 0, z: .pi / 4, duration: 0.1)
        let unrollAction = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.3)
        let rollSequence = SCNAction.sequence([rollAction, .wait(duration: 0.2), unrollAction])

        playerNode.runAction(moveAction)
        playerNode.runAction(rollSequence)
    }

    func swipeRight() {
        if !isGamePlaying || currentLane >= 1 { return }
        currentLane = min(laneCount - 1, currentLane + 1)

        animateControlSurfaces(roll: -.pi / 8, yaw: .pi / 10) // Animate surfaces

        let moveAction = SCNAction.moveBy(x: CGFloat(laneWidth), y: 0, z: 0, duration: 0.2)
        let rollAction = SCNAction.rotateBy(x: 0, y: 0, z: -.pi / 4, duration: 0.1)
        let unrollAction = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.3)
        let rollSequence = SCNAction.sequence([rollAction, .wait(duration: 0.2), unrollAction])

        playerNode.runAction(moveAction)
        playerNode.runAction(rollSequence)
    }
*/
    func swipeUp() {
        if !isGamePlaying || playerNode.action(forKey: "maneuver") != nil { return }

        let selectedManeuver = CustomizationManager.loadSelectedManeuver()
        var action = SCNAction()

        switch selectedManeuver {
        case .barrelRoll:
            animateControlSurfaces(roll: .pi / 8) // Animate ailerons for a roll
            action = barrelRollAction()
        case .flip:
            animateControlSurfaces(pitch: .pi / 6) // Animate elevators for a pitch up
            action = flipAction()
        case .loop:
            animateControlSurfaces(pitch: .pi / 6) // Animate elevators for a pitch up
            action = loopAction()
        case .hammerhead:
            animateControlSurfaces(pitch: .pi / 4, yaw: .pi / 8) // Animate for a sharp pull-up and yaw
            action = hammerheadAction()
        default:
            animateControlSurfaces(pitch: .pi / 12) // A gentle pitch up for the jump
            action = defaultJumpAction()
        }
        
        playerNode.runAction(action, forKey: "maneuver")
    }
    
    func swipeDown() {
        if !isGamePlaying { return }
        let scaleDown = SCNAction.scale(to: 0.5, duration: 0.2)
        let scaleUp = SCNAction.scale(to: 1.0, duration: 0.2)
        playerNode.runAction(SCNAction.sequence([scaleDown, scaleUp]))
    }
    
    // MARK: - Scene & Model Creation
    private func setupBackground() {
        // --- Create a multi-layered parallax starfield ---
        
        // Layer 1: Close, fast-moving stars
        let starsClose = SCNParticleSystem()
        starsClose.particleImage = UIImage(systemName: "sparkle")
        starsClose.birthRate = 150
        starsClose.particleSize = 0.04
        starsClose.particleLifeSpan = 8
        starsClose.particleVelocity = 5
        starsClose.emitterShape = SCNBox(width: 150, height: 1, length: 150, chamferRadius: 0)
        let starsNodeClose = SCNNode()
        starsNodeClose.addParticleSystem(starsClose)
        starsNodeClose.position = SCNVector3(x: 0, y: 50, z: -80)
        rootNode.addChildNode(starsNodeClose)
        
        // Layer 2: Distant, slow-moving stars
        let starsFar = SCNParticleSystem()
        starsFar.particleImage = UIImage(systemName: "sparkle")
        starsFar.birthRate = 100
        starsFar.particleSize = 0.02
        starsFar.particleLifeSpan = 15
        starsFar.particleVelocity = 2
        starsFar.emitterShape = SCNBox(width: 200, height: 1, length: 200, chamferRadius: 0)
        let starsNodeFar = SCNNode()
        starsNodeFar.addParticleSystem(starsFar)
        starsNodeFar.position = SCNVector3(x: 0, y: 70, z: -150)
        rootNode.addChildNode(starsNodeFar)

        // --- Add Planets and Galaxies to the scene ---
        for _ in 0..<3 {
            let planet = createPlanetNode()
            planet.position = SCNVector3(x: Float.random(in: -150...150), y: Float.random(in: -40...40), z: Float.random(in: -300 ... -200))
            rootNode.addChildNode(planet)
        }
        
        for _ in 0..<5 {
            let galaxy = createGalaxyNode()
            galaxy.position = SCNVector3(x: Float.random(in: -200...200), y: Float.random(in: -50...50), z: Float.random(in: -500 ... -400))
            rootNode.addChildNode(galaxy)
        }

        background.contents = UIColor.black
    }
    
    private func createConstellationImage() -> UIImage {
        let size = CGSize(width: 256, height: 256)
        UIGraphicsBeginImageContextWithOptions(size, false, 0)
        let context = UIGraphicsGetCurrentContext()!
        
        let randomColor = UIColor(hue: CGFloat.random(in: 0.5...0.8), saturation: 0.6, brightness: 1.0, alpha: 0.8)
        context.setStrokeColor(randomColor.cgColor)
        context.setLineWidth(1.5)
        
        let starCount = Int.random(in: 4...7)
        var points: [CGPoint] = []
        for _ in 0..<starCount {
            points.append(CGPoint(x: Int.random(in: 20...236), y: Int.random(in: 20...236)))
        }
        
        for i in 0..<points.count - 1 {
            context.move(to: points[i])
            context.addLine(to: points[i+1])
        }
        context.strokePath()
        
        for point in points {
            let starSize = CGFloat.random(in: 3...6)
            context.setFillColor(randomColor.withAlphaComponent(0.9).cgColor)
            context.fillEllipse(in: CGRect(x: point.x - starSize/2, y: point.y - starSize/2, width: starSize, height: starSize))
        }
        
        let image = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        return image
    }

    private func createConstellationNode() -> SCNNode {
        let image = createConstellationImage()
        let plane = SCNPlane(width: 30, height: 30)
        let material = SCNMaterial()
        material.diffuse.contents = image
        material.emission.contents = image
        material.isDoubleSided = true
        material.blendMode = .add
        plane.materials = [material]
        return SCNNode(geometry: plane)
    }
    
/* BBS
    private func createBillboardNode() -> SCNNode {
        let brandNames = ["Galaxy Gulp", "Stardust Snacks", "Rocket Fizz", "Comet Cleats"]
        let brandName = brandNames.randomElement()!
        
        let billboardNode = SCNNode()
        
        let text = SCNText(string: brandName, extrusionDepth: 0.5)
        text.font = UIFont(name: "AvenirNext-Heavy", size: 4)
        text.containerFrame = CGRect(origin: .zero, size: CGSize(width: 20, height: 5))
        text.alignmentMode = CATextLayerAlignmentMode.center.rawValue
        
        let textWrapperNode = SCNNode(geometry: text)
        let (min, max) = textWrapperNode.boundingBox
        textWrapperNode.position.x -= (max.x - min.x) / 2
        textWrapperNode.position.y -= (max.y - min.y) / 2

        let textMaterial = SCNMaterial()
        textMaterial.emission.contents = UIColor.white
        text.materials = [textMaterial]
        
        let panel = SCNPlane(width: 25, height: 8)
        let panelMaterial = SCNMaterial()
        panelMaterial.diffuse.contents = UIColor.blue.withAlphaComponent(0.2)
        panelMaterial.emission.contents = UIColor.blue
        panelMaterial.emission.intensity = 0.4
        panelMaterial.blendMode = .add
        panel.materials = [panelMaterial]
        let panelNode = SCNNode(geometry: panel)
        
        billboardNode.addChildNode(panelNode)
        billboardNode.addChildNode(textWrapperNode)
        
        return billboardNode
    }
 */
    
    private func setupCamera() {
        cameraNode = SCNNode(); cameraNode.camera = SCNCamera()
        cameraNode.position = SCNVector3(x: 0, y: 5, z: 15)
        cameraNode.name = "camera" // Assign name
        rootNode.addChildNode(cameraNode)
    }

/* 3D jet model and lighting
    private func setupLighting() {
        // --- Start of Corrected Code ---
        // Create a strong, bright light that will illuminate the jet
        let ambientLightNode = SCNNode()
        ambientLightNode.light = SCNLight()
        ambientLightNode.light!.type = .ambient
        ambientLightNode.light!.color = UIColor.white
        rootNode.addChildNode(ambientLightNode)

        // Create a directional light that shines from above
        let directionalLight = SCNNode()
        directionalLight.light = SCNLight()
        directionalLight.light!.type = .directional
        directionalLight.light!.color = UIColor(white: 0.8, alpha: 1.0)
        directionalLight.eulerAngles = SCNVector3(x: -.pi / 3, y: 0, z: 0)
        rootNode.addChildNode(directionalLight)
        // --- End of Corrected Code ---
    }
    private func createPlayerNode(model: JetModel, skin: JetSkin) -> SCNNode {
        // Load the jet scene from the file
        guard let jetScene = SCNScene(named: "art.scnassets/jet.scn") else {
            fatalError("Failed to load jet.scn")
        }

        // Grab the main node from the scene
        guard let jetNode = jetScene.rootNode.childNodes.first else {
            fatalError("Scene file contains no nodes.")
        }

        // Adjust the scale of the jet
        let scale: Float = 0.01
        jetNode.scale = SCNVector3(scale, scale, scale)

        // Apply a simple, light-receptive material
        let material = SCNMaterial()
        material.diffuse.contents = skin.color
        material.lightingModel = .blinn // A good, standard lighting model

        jetNode.enumerateHierarchy { (node, _) in
            node.geometry?.materials = [material]
        }

        // --- Add the engine flame ---
        let flame = SCNParticleSystem()
        flame.particleImage = UIImage(systemName: "flame.fill")
        flame.birthRate = 800
        flame.particleSize = 0.05
        flame.particleLifeSpan = 0.1
        flame.particleColor = .orange
        flame.emitterShape = SCNSphere(radius: 0.05)
        let flameNode = SCNNode()
        flameNode.position = SCNVector3(x: 0, y: 0.1, z: -0.8)
        flameNode.addParticleSystem(flame)
        jetNode.addChildNode(flameNode)

        return jetNode
    }
*/

    private func setupLighting() {
        let omniLightNode = SCNNode(); omniLightNode.light = SCNLight(); omniLightNode.light!.type = .omni
        omniLightNode.position = SCNVector3(x: 0, y: 10, z: 10)
        rootNode.addChildNode(omniLightNode)
        
        let ambientLightNode = SCNNode(); ambientLightNode.light = SCNLight(); ambientLightNode.light!.type = .ambient
        ambientLightNode.light!.color = UIColor.darkGray
        rootNode.addChildNode(ambientLightNode)
    }

    private func createPlayerNode(model: JetModel, skin: JetSkin) -> SCNNode {
        switch model {
        case .standard:
            return createStandardJet(skin: skin)
        case .interceptor:
            return createInterceptorJet(skin: skin)
        case .goliath:
            return createStandardJet(skin: skin) // Or a new goliath model
        case .stealth:
            return createInterceptorJet(skin: skin) // Or a new stealth model
        case .f3:
            return createF3Jet(skin: skin)
        }
    }

    private func createStandardJet(skin: JetSkin) -> SCNNode {
        let jet = SCNNode()

        let fuselage = SCNNode(geometry: SCNCylinder(radius: 0.4, height: 2.5))
        fuselage.eulerAngles.x = .pi / 2
        fuselage.geometry?.firstMaterial?.diffuse.contents = skin.color
        jet.addChildNode(fuselage)

        let cockpit = SCNNode(geometry: SCNSphere(radius: 0.5))
        cockpit.position = SCNVector3(x: 0, y: 0.1, z: 0.9)
        cockpit.geometry?.firstMaterial?.diffuse.contents = UIColor.cyan.withAlphaComponent(0.7)
        jet.addChildNode(cockpit)

        let wing = SCNNode(geometry: SCNBox(width: 3.0, height: 0.1, length: 1.0, chamferRadius: 0.05))
        wing.geometry?.firstMaterial?.diffuse.contents = skin.color.withAlphaComponent(0.8)
        jet.addChildNode(wing)

        // --- Add Ailerons ---
        let leftAileron = SCNNode(geometry: SCNBox(width: 0.8, height: 0.1, length: 0.4, chamferRadius: 0.02))
        leftAileron.name = "leftAileron"
        leftAileron.position = SCNVector3(x: -1.1, y: 0, z: -0.3)
        leftAileron.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        wing.addChildNode(leftAileron)

        let rightAileron = SCNNode(geometry: SCNBox(width: 0.8, height: 0.1, length: 0.4, chamferRadius: 0.02))
        rightAileron.name = "rightAileron"
        rightAileron.position = SCNVector3(x: 1.1, y: 0, z: -0.3)
        rightAileron.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        wing.addChildNode(rightAileron)
        // --------------------

        let tail = SCNNode(geometry: SCNBox(width: 0.1, height: 0.8, length: 0.5, chamferRadius: 0.02))
        tail.position = SCNVector3(x: 0, y: 0.5, z: -1.0)
        tail.geometry?.firstMaterial?.diffuse.contents = skin.color.withAlphaComponent(0.8)
        jet.addChildNode(tail)

        // --- Add Rudder ---
        let rudder = SCNNode(geometry: SCNBox(width: 0.1, height: 0.4, length: 0.3, chamferRadius: 0.01))
        rudder.name = "rudder"
        rudder.position = SCNVector3(x: 0, y: 0.2, z: -0.1)
        rudder.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        tail.addChildNode(rudder)
        // ------------------

        let flame = SCNParticleSystem()
        flame.particleImage = UIImage(systemName: "flame.fill")
        flame.birthRate = 500
        flame.particleSize = 0.2
        flame.particleLifeSpan = 0.1
        flame.particleColor = .orange
        flame.emitterShape = SCNSphere(radius: 0.1)
        let flameNode = SCNNode()
        flameNode.position = SCNVector3(x: 0, y: 0, z: -1.5)
        flameNode.addParticleSystem(flame)
        jet.addChildNode(flameNode)

        return jet
    }

    private func createInterceptorJet(skin: JetSkin) -> SCNNode {
        let jet = SCNNode()

        let fuselage = SCNNode(geometry: SCNBox(width: 0.8, height: 0.6, length: 3.0, chamferRadius: 0.2))
        fuselage.geometry?.firstMaterial?.diffuse.contents = skin.color
        jet.addChildNode(fuselage)
        
        let cockpit = SCNNode(geometry: SCNPyramid(width: 0.8, height: 0.5, length: 0.8))
        cockpit.eulerAngles.x = .pi / 2
        cockpit.position = SCNVector3(x: 0, y: 0.2, z: 1.2)
        cockpit.geometry?.firstMaterial?.diffuse.contents = UIColor.cyan.withAlphaComponent(0.7)
        jet.addChildNode(cockpit)
        
        let wing1 = SCNNode(geometry: SCNBox(width: 1.5, height: 0.1, length: 1.5, chamferRadius: 0.05))
        wing1.eulerAngles.y = -.pi / 6
        wing1.position = SCNVector3(x: -1.0, y: 0, z: 0)
        wing1.geometry?.firstMaterial?.diffuse.contents = skin.color.withAlphaComponent(0.8)
        jet.addChildNode(wing1)
        
        // --- Add Left Aileron ---
        let leftAileron = SCNNode(geometry: SCNBox(width: 0.6, height: 0.1, length: 0.5, chamferRadius: 0.02))
        leftAileron.name = "leftAileron"
        leftAileron.position = SCNVector3(x: -0.4, y: 0, z: -0.5)
        leftAileron.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        wing1.addChildNode(leftAileron)
        // ------------------------

        let wing2 = SCNNode(geometry: SCNBox(width: 1.5, height: 0.1, length: 1.5, chamferRadius: 0.05))
        wing2.eulerAngles.y = .pi / 6
        wing2.position = SCNVector3(x: 1.0, y: 0, z: 0)
        wing2.geometry?.firstMaterial?.diffuse.contents = skin.color.withAlphaComponent(0.8)
        jet.addChildNode(wing2)

        // --- Add Right Aileron ---
        let rightAileron = SCNNode(geometry: SCNBox(width: 0.6, height: 0.1, length: 0.5, chamferRadius: 0.02))
        rightAileron.name = "rightAileron"
        rightAileron.position = SCNVector3(x: 0.4, y: 0, z: -0.5)
        rightAileron.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        wing2.addChildNode(rightAileron)
        // -------------------------

        // --- Add Rudder to Fuselage (as Interceptor has no main tail) ---
        let rudder = SCNNode(geometry: SCNBox(width: 0.1, height: 0.4, length: 0.3, chamferRadius: 0.01))
        rudder.name = "rudder"
        rudder.position = SCNVector3(x: 0, y: 0.4, z: -1.4)
        rudder.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        fuselage.addChildNode(rudder)
        // ----------------------------------------------------------------

        let flame = SCNParticleSystem()
        flame.particleImage = UIImage(systemName: "flame.fill")
        flame.birthRate = 500
        flame.particleSize = 0.2
        flame.particleLifeSpan = 0.1
        flame.particleColor = .orange
        flame.emitterShape = SCNSphere(radius: 0.1)
        let flameNode = SCNNode()
        flameNode.position = SCNVector3(x: 0, y: 0, z: -1.5)
        flameNode.addParticleSystem(flame)
        jet.addChildNode(flameNode)
        
        return jet
    }
    
    private func createF3Jet(skin: JetSkin) -> SCNNode {
        let jet = SCNNode()

        // Main body
        let fuselage = SCNNode(geometry: SCNBox(width: 1.0, height: 0.7, length: 3.5, chamferRadius: 0.2))
        fuselage.geometry?.firstMaterial?.diffuse.contents = (skin == .patriot) ? UIColor.blue : skin.color
        jet.addChildNode(fuselage)

        // Arrow-head cockpit
        let cockpit = SCNNode(geometry: SCNPyramid(width: 1.0, height: 0.6, length: 1.2))
        cockpit.eulerAngles.x = .pi / 2
        cockpit.position = SCNVector3(x: 0, y: 0.25, z: 1.4)
        cockpit.geometry?.firstMaterial?.diffuse.contents = UIColor.cyan.withAlphaComponent(0.8)
        jet.addChildNode(cockpit)

        // Swept-back wings
        let leftWing = SCNNode(geometry: SCNBox(width: 2.0, height: 0.1, length: 1.5, chamferRadius: 0.05))
        leftWing.eulerAngles.y = .pi / 5
        leftWing.position = SCNVector3(x: -1.2, y: 0, z: 0.5)
        leftWing.geometry?.firstMaterial?.diffuse.contents = (skin == .patriot) ? UIColor.white : skin.color.withAlphaComponent(0.9)
        jet.addChildNode(leftWing)

        // --- Add Left Aileron ---
        let leftAileron = SCNNode(geometry: SCNBox(width: 0.8, height: 0.1, length: 0.5, chamferRadius: 0.02))
        leftAileron.name = "leftAileron"
        leftAileron.position = SCNVector3(x: -0.5, y: 0, z: -0.5)
        leftAileron.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        leftWing.addChildNode(leftAileron)
        // ------------------------

        let rightWing = SCNNode(geometry: SCNBox(width: 2.0, height: 0.1, length: 1.5, chamferRadius: 0.05))
        rightWing.eulerAngles.y = -.pi / 5
        rightWing.position = SCNVector3(x: 1.2, y: 0, z: 0.5)
        rightWing.geometry?.firstMaterial?.diffuse.contents = (skin == .patriot) ? UIColor.white : skin.color.withAlphaComponent(0.9)
        jet.addChildNode(rightWing)

        // --- Add Right Aileron ---
        let rightAileron = SCNNode(geometry: SCNBox(width: 0.8, height: 0.1, length: 0.5, chamferRadius: 0.02))
        rightAileron.name = "rightAileron"
        rightAileron.position = SCNVector3(x: 0.5, y: 0, z: -0.5)
        rightAileron.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        rightWing.addChildNode(rightAileron)
        // -------------------------
        
        // Twin tail fins
        let tail1 = SCNNode(geometry: SCNBox(width: 0.1, height: 0.8, length: 0.8, chamferRadius: 0.02))
        tail1.position = SCNVector3(x: -0.3, y: 0.45, z: -1.5)
        tail1.eulerAngles.y = -.pi / 12
        tail1.geometry?.firstMaterial?.diffuse.contents = (skin == .patriot) ? UIColor.red : skin.color.withAlphaComponent(0.9)
        jet.addChildNode(tail1)
        
        // --- Add Rudder to Left Tail Fin ---
        let rudder1 = SCNNode(geometry: SCNBox(width: 0.1, height: 0.4, length: 0.4, chamferRadius: 0.01))
        rudder1.name = "rudder" // The animation function will find all nodes with this name
        rudder1.position = SCNVector3(x: 0, y: 0.2, z: -0.2)
        rudder1.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        tail1.addChildNode(rudder1)
        // -----------------------------------

        let tail2 = SCNNode(geometry: SCNBox(width: 0.1, height: 0.8, length: 0.8, chamferRadius: 0.02))
        tail2.position = SCNVector3(x: 0.3, y: 0.45, z: -1.5)
        tail2.eulerAngles.y = .pi / 12
        tail2.geometry?.firstMaterial?.diffuse.contents = (skin == .patriot) ? UIColor.red : skin.color.withAlphaComponent(0.9)
        jet.addChildNode(tail2)

        // --- Add Rudder to Right Tail Fin ---
        let rudder2 = SCNNode(geometry: SCNBox(width: 0.1, height: 0.4, length: 0.4, chamferRadius: 0.01))
        rudder2.name = "rudder" // The animation function will find all nodes with this name
        rudder2.position = SCNVector3(x: 0, y: 0.2, z: -0.2)
        rudder2.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        tail2.addChildNode(rudder2)
        // ------------------------------------

        // Engine flame
        let flame = SCNParticleSystem()
        flame.particleImage = UIImage(systemName: "flame.fill")
        flame.birthRate = 800
        flame.particleSize = 0.25
        flame.particleLifeSpan = 0.1
        flame.particleColor = .orange
        flame.emitterShape = SCNSphere(radius: 0.15)
        let flameNode = SCNNode()
        flameNode.position = SCNVector3(x: 0, y: 0, z: -2.0)
        flameNode.addParticleSystem(flame)
        jet.addChildNode(flameNode)
        
        return jet
    }
    
    private func createEnemyJetNode() -> SCNNode {
        let enemyJet = SCNNode()
        
        let fuselage = SCNNode(geometry: SCNCylinder(radius: 0.3, height: 2.0))
        fuselage.eulerAngles.x = .pi / 2
        fuselage.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0)
        enemyJet.addChildNode(fuselage)
        
        let cockpit = SCNNode(geometry: SCNSphere(radius: 0.4))
        cockpit.position = SCNVector3(x: 0, y: 0.1, z: 0.7)
        cockpit.geometry?.firstMaterial?.diffuse.contents = UIColor.red.withAlphaComponent(0.8)
        enemyJet.addChildNode(cockpit)
        
        let wing = SCNNode(geometry: SCNBox(width: 2.5, height: 0.1, length: 0.8, chamferRadius: 0.05))
        wing.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.3, green: 0.3, blue: 0.3, alpha: 1.0)
        enemyJet.addChildNode(wing)
        
        let tail = SCNNode(geometry: SCNBox(width: 0.1, height: 0.6, length: 0.4, chamferRadius: 0.02))
        tail.position = SCNVector3(x: 0, y: 0.4, z: -0.8)
        tail.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.3, green: 0.3, blue: 0.3, alpha: 1.0)
        enemyJet.addChildNode(tail)
        
        return enemyJet
    }
    
    private func createBossNode(level: Int) -> SCNNode {
        let boss = createEnemyJetNode()
        let scale = 1.5 + CGFloat(level - 1) * 0.2
        boss.scale = SCNVector3(scale, scale, scale)
        boss.name = "boss"
        
        let physicsShape = SCNPhysicsShape(geometry: SCNBox(width: 2.8 * scale, height: 1.0 * scale, length: 2.5 * scale, chamferRadius: 0.0), options: nil)
        let physicsBody = SCNPhysicsBody(type: .kinematic, shape: physicsShape)
        physicsBody.categoryBitMask = PhysicsCategory.boss
        physicsBody.contactTestBitMask = PhysicsCategory.player | PhysicsCategory.playerLaser
        boss.physicsBody = physicsBody
        
        return boss
    }
    
    private func createPowerUpNode(type: PowerUpType) -> SCNNode {
        let powerUpNode = SCNNode()
        powerUpNode.name = type.rawValue
        
        let visualNode: SCNNode
        switch type {
        case .points:
            visualNode = SCNNode(geometry: SCNTorus(ringRadius: 0.5, pipeRadius: 0.1))
            visualNode.geometry?.firstMaterial?.diffuse.contents = UIColor.yellow
            visualNode.geometry?.firstMaterial?.emission.contents = UIColor.yellow
        case .screenClear:
            visualNode = SCNNode(geometry: SCNSphere(radius: 0.4))
            visualNode.geometry?.firstMaterial?.diffuse.contents = UIColor.purple
            visualNode.geometry?.firstMaterial?.emission.contents = UIColor.purple
            visualNode.runAction(.repeatForever(.sequence([.scale(to: 1.2, duration: 0.5), .scale(to: 1.0, duration: 0.5)])))
        case .health:
            let heart = SCNNode()
            let box1 = SCNNode(geometry: SCNBox(width: 0.8, height: 0.8, length: 0.2, chamferRadius: 0.1))
            box1.geometry?.firstMaterial?.diffuse.contents = UIColor.red
            box1.geometry?.firstMaterial?.emission.contents = UIColor.red
            let box2 = SCNNode(geometry: SCNBox(width: 0.8, height: 0.8, length: 0.2, chamferRadius: 0.1))
            box2.geometry?.firstMaterial?.diffuse.contents = UIColor.red
            box2.geometry?.firstMaterial?.emission.contents = UIColor.red
            box2.eulerAngles.z = .pi / 4
            heart.addChildNode(box1)
            heart.addChildNode(box2)
            visualNode = heart
        case .shield:
            visualNode = SCNNode(geometry: SCNSphere(radius: 0.5))
            visualNode.geometry?.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.8)
            visualNode.geometry?.firstMaterial?.emission.contents = UIColor.blue
        case .freeze:
            visualNode = SCNNode(geometry: SCNBox(width: 0.8, height: 0.8, length: 0.8, chamferRadius: 0.2))
            visualNode.geometry?.firstMaterial?.diffuse.contents = UIColor.cyan.withAlphaComponent(0.9)
            visualNode.geometry?.firstMaterial?.emission.contents = UIColor.cyan
            for i in 1...2 {
                let arm = SCNNode(geometry: SCNBox(width: 0.2, height: 1.5, length: 0.2, chamferRadius: 0.0))
                arm.geometry?.firstMaterial?.diffuse.contents = UIColor.cyan.withAlphaComponent(0.9)
                arm.geometry?.firstMaterial?.emission.contents = UIColor.cyan
                arm.eulerAngles.z = .pi / 2 * Float(i)
                visualNode.addChildNode(arm)
            }
        case .rapidFire:
            visualNode = SCNNode()
            let brandNode = createBrandTextNode(brand: "Blaze-Away!")
            brandNode.position.y = 0.5
            visualNode.addChildNode(brandNode)
            for i in 0..<3 {
                let laser = SCNNode(geometry: SCNCapsule(capRadius: 0.08, height: 0.5))
                laser.geometry?.firstMaterial?.diffuse.contents = UIColor.orange
                laser.geometry?.firstMaterial?.emission.contents = UIColor.orange
                laser.position.x = Float(i) * 0.3 - 0.3
                visualNode.addChildNode(laser)
            }
            
        case .orbAttractor:
            visualNode = SCNNode()
            let magnetU = SCNNode(geometry: SCNCylinder(radius: 0.1, height: 0.8))
            magnetU.geometry?.firstMaterial?.diffuse.contents = UIColor.red
            let magnetSide1 = SCNNode(geometry: SCNBox(width: 0.2, height: 0.4, length: 0.2, chamferRadius: 0.0))
            magnetSide1.position = SCNVector3(x: -0.3, y: 0.2, z: 0)
            let magnetSide2 = SCNNode(geometry: SCNBox(width: 0.2, height: 0.4, length: 0.2, chamferRadius: 0.0))
            magnetSide2.position = SCNVector3(x: 0.3, y: 0.2, z: 0)

            visualNode.addChildNode(magnetU)
            visualNode.addChildNode(magnetSide1)
            visualNode.addChildNode(magnetSide2)
        }
        
        powerUpNode.addChildNode(visualNode)
        powerUpNode.runAction(.repeatForever(.rotateBy(x: 0, y: 1, z: 0, duration: 1.5)))
        return powerUpNode
    }
    
    private func createBrandTextNode(brand: String) -> SCNNode {
        let text = SCNText(string: brand, extrusionDepth: 0.2)
        text.font = UIFont(name: "AvenirNext-Bold", size: 1)
        text.alignmentMode = CATextLayerAlignmentMode.center.rawValue
        let textNode = SCNNode(geometry: text)
        let (min, max) = textNode.boundingBox
        textNode.pivot = SCNMatrix4MakeTranslation((max.x - min.x) / 2 + min.x, (max.y - min.y) / 2 + min.y, 0)
        textNode.scale = SCNVector3(0.5, 0.5, 0.5)
        return textNode
    }

    private func setupPlayer() {
        playerNode = createPlayerNode(model: CustomizationManager.loadJetModel(), skin: CustomizationManager.loadJetSkin())
        playerNode.name = "player" // Assign name
        playerNode.position = SCNVector3(x: 0, y: 0.5, z: 0)
        
        // --- Start of New Code for v shaped lanes---
        // Set the initial position to the center lane (lane 2)
        // --- Start of Corrected Code ---
        // Set the initial position using the same logic as moveToLane
        let centerLane = Float(laneCount / 2)
        let initialX = (Float(currentLane) - centerLane) * laneWidth
        let initialY = abs(Float(currentLane) - centerLane) * laneHeightMultiplier + 0.5
        playerNode.position = SCNVector3(x: initialX, y: initialY, z: 0)
        // --- End of Corrected Code ---
        let physicsShape = SCNPhysicsShape(geometry: SCNBox(width: 2.8, height: 1.0, length: 2.5, chamferRadius: 0.0), options: nil)
        let physicsBody = SCNPhysicsBody(type: .kinematic, shape: physicsShape)
        physicsBody.categoryBitMask = PhysicsCategory.player
        physicsBody.contactTestBitMask = PhysicsCategory.obstacle | PhysicsCategory.aura | PhysicsCategory.enemyLaser | PhysicsCategory.powerUp | PhysicsCategory.boss
        playerNode.physicsBody = physicsBody
        
        rootNode.addChildNode(playerNode)
    }
    
    //Elite enemy Jets and Boss
    private func createEliteEnemyJetNode() -> SCNNode {
        let eliteJet = SCNNode()

        let fuselage = SCNNode(geometry: SCNCylinder(radius: 0.3, height: 2.0))
        fuselage.eulerAngles.x = .pi / 2
        fuselage.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.2, green: 0.2, blue: 0.2, alpha: 1.0)
        eliteJet.addChildNode(fuselage)
        
        let cockpit = SCNNode(geometry: SCNSphere(radius: 0.4))
        cockpit.position = SCNVector3(x: 0, y: 0.1, z: 0.7)
        cockpit.geometry?.firstMaterial?.diffuse.contents = UIColor.red.withAlphaComponent(0.8)
        eliteJet.addChildNode(cockpit)
        
        let wing = SCNNode(geometry: SCNBox(width: 2.5, height: 0.1, length: 0.8, chamferRadius: 0.05))
        wing.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.3, green: 0.3, blue: 0.3, alpha: 1.0)
        eliteJet.addChildNode(wing)
        
        let tail = SCNNode(geometry: SCNBox(width: 0.1, height: 0.6, length: 0.4, chamferRadius: 0.02))
        tail.position = SCNVector3(x: 0, y: 0.4, z: -0.8)
        tail.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.3, green: 0.3, blue: 0.3, alpha: 1.0)
        eliteJet.addChildNode(tail)

        return eliteJet
    }

    private func createEliteBossNode(level: Int) -> SCNNode {
        let boss = createEliteEnemyJetNode()
        let scale = 1.8 + CGFloat(level - 2) * 0.2 // Start larger and scale up
        boss.scale = SCNVector3(scale, scale, scale)
        boss.name = "boss"

        let physicsShape = SCNPhysicsShape(geometry: SCNBox(width: 3.5 * scale, height: 1.0 * scale, length: 2.5 * scale, chamferRadius: 0.0), options: nil)
        let physicsBody = SCNPhysicsBody(type: .kinematic, shape: physicsShape)
        physicsBody.categoryBitMask = PhysicsCategory.boss
        physicsBody.contactTestBitMask = PhysicsCategory.player | PhysicsCategory.playerLaser
        boss.physicsBody = physicsBody

        return boss
    }
    
    //Track Elite jets movement
    private func addMovement(to enemyNode: SCNNode) {
        let moveSide = SCNAction.run { (node) in
            let lane = [-1, 0, 1].randomElement()!
            let moveAction = SCNAction.move(to: SCNVector3(x: Float(lane) * self.laneWidth, y: node.position.y, z: node.position.z), duration: 1.5)
            node.runAction(moveAction)
        }

        let jump = SCNAction.run { (node) in
            let jumpUp = SCNAction.moveBy(x: 0, y: 2, z: 0, duration: 0.4)
            jumpUp.timingMode = .easeOut
            let jumpDown = SCNAction.moveBy(x: 0, y: -2, z: 0, duration: 0.5)
            jumpDown.timingMode = .easeIn
            node.runAction(SCNAction.sequence([jumpUp, jumpDown]))
        }

        // --- Start of Corrected Code ---
        // FIX: Ensure the range is always valid
        let randomWaitDuration = TimeInterval.random(in: 1.5...3.5)
        let wait = SCNAction.wait(duration: randomWaitDuration)
        // --- End of Corrected Code ---

        let chooseMove = SCNAction.run { (node) in
            if Bool.random() {
                node.runAction(moveSide)
            } else {
                node.runAction(jump)
            }
        }

        enemyNode.runAction(SCNAction.repeatForever(SCNAction.sequence([wait, chooseMove])))
    }

    // MARK: - Maneuver Actions

    private func defaultJumpAction() -> SCNAction {
        let jumpUp = SCNAction.moveBy(x: 0, y: 3, z: 0, duration: 0.3)
        jumpUp.timingMode = .easeOut
        let jumpDown = SCNAction.moveBy(x: 0, y: -3, z: 0, duration: 0.4)
        jumpDown.timingMode = .easeIn
        return SCNAction.sequence([jumpUp, jumpDown])
    }

    private func barrelRollAction() -> SCNAction {
        let roll = SCNAction.rotateBy(x: 0, y: 0, z: .pi * 2, duration: 0.5)
        return roll
    }

    private func flipAction() -> SCNAction {
        let jumpHeight: CGFloat = 3.0
        let jumpDuration: TimeInterval = 0.4
        
        let jumpUp = SCNAction.moveBy(x: 0, y: jumpHeight, z: 0, duration: jumpDuration / 2)
        jumpUp.timingMode = .easeOut
        let jumpDown = SCNAction.moveBy(x: 0, y: -jumpHeight, z: 0, duration: jumpDuration / 2)
        jumpDown.timingMode = .easeIn
        
        let flip = SCNAction.rotateBy(x: .pi * 2, y: 0, z: 0, duration: jumpDuration)
        
        return SCNAction.group([flip, SCNAction.sequence([jumpUp, jumpDown])])
    }

    private func loopAction() -> SCNAction {
        let forwardMove: CGFloat = -15.0
        let loopHeight: CGFloat = 8.0
        let duration: TimeInterval = 1.0

        let halfLoopUp = SCNAction.move(by: SCNVector3(0, loopHeight, forwardMove / 2), duration: duration / 2)
        halfLoopUp.timingMode = .easeInEaseOut
        let halfLoopDown = SCNAction.move(by: SCNVector3(0, -loopHeight, forwardMove / 2), duration: duration / 2)
        halfLoopDown.timingMode = .easeInEaseOut

        let loopMove = SCNAction.sequence([halfLoopUp, halfLoopDown])
        let pitch = SCNAction.rotateBy(x: .pi * 2, y: 0, z: 0, duration: duration)
        
        return SCNAction.group([loopMove, pitch])
    }

    private func hammerheadAction() -> SCNAction {
        let stallHeight: CGFloat = 10.0
        let duration: TimeInterval = 1.5

        let stallUp = SCNAction.moveBy(x: 0, y: stallHeight, z: 0, duration: duration / 2)
        stallUp.timingMode = .easeOut
        
        let pivot = SCNAction.rotateTo(x: 0, y: .pi, z: 0, duration: duration / 3)
        
        let dive = SCNAction.moveBy(x: 0, y: -stallHeight, z: 0, duration: duration / 2)
        dive.timingMode = .easeIn

        return SCNAction.sequence([stallUp, pivot, dive])
    }
    
    // MARK: - Control Surface Animations

    private func animateControlSurfaces(roll: CGFloat = 0, pitch: CGFloat = 0, yaw: CGFloat = 0) {
        guard let player = playerNode else { return }

        // Find the control surface nodes
        let leftAileron = player.childNode(withName: "leftAileron", recursively: true)
        let rightAileron = player.childNode(withName: "rightAileron", recursively: true)
        let rudder = player.childNode(withName: "rudder", recursively: true)
        // You can also add elevators to the horizontal tail fins for pitch

        // Create the animations
        let duration: TimeInterval = 0.1

        let aileronAction = SCNAction.rotateTo(x: roll, y: 0, z: 0, duration: duration)
        let rudderAction = SCNAction.rotateTo(x: 0, y: yaw, z: 0, duration: duration)
        
        // Run the animations
        leftAileron?.runAction(aileronAction)
        rightAileron?.runAction(aileronAction.reversed())
        rudder?.runAction(rudderAction)

        // Create a reset action
        let wait = SCNAction.wait(duration: 0.5)
        let resetAction = SCNAction.run { _ in
            leftAileron?.runAction(SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.2))
            rightAileron?.runAction(SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.2))
            rudder?.runAction(SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.2))
        }

        player.runAction(SCNAction.sequence([wait, resetAction]))
    }
    
    private func createPlanetNode() -> SCNNode {
        let planet = SCNNode(geometry: SCNSphere(radius: CGFloat.random(in: 15...30)))
        
        let planetTextures = ["gal-1.jpg", "gal-2.jpg"]
        
        // --- Start of Corrected Code ---
        // Safely unwrap the random element and the UIImage to prevent crashes
        if let textureName = planetTextures.randomElement(),
           let image = UIImage(named: textureName) {
            planet.geometry?.firstMaterial?.diffuse.contents = image
        } else {
            // Fallback to a solid color if the image can't be found
            print("Error: Could not load a planet texture. Check your filenames in art.scnassets.")
            planet.geometry?.firstMaterial?.diffuse.contents = UIColor.red
        }
        // --- End of Corrected Code ---
        
        let rotation = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: TimeInterval.random(in: 30...60))
        planet.runAction(SCNAction.repeatForever(rotation))
        
        return planet
    }

    private func createGalaxyNode() -> SCNNode {
        let galaxy = SCNNode(geometry: SCNPlane(width: 100, height: 100))
        
        // --- Start of Corrected Code ---
        // Safely unwrap the UIImage to prevent crashes
        if let image = UIImage(named: "gal-3.jpg") {
            galaxy.geometry?.firstMaterial?.diffuse.contents = image
        } else {
            // Fallback to a solid color if the image can't be found
            print("Error: Could not load galaxy.png. Check your filename in art.scnassets.")
            galaxy.geometry?.firstMaterial?.diffuse.contents = UIColor.purple
        }
        // --- End of Corrected Code ---
        
        galaxy.geometry?.firstMaterial?.blendMode = .add
        galaxy.opacity = 0.5
        
        galaxy.constraints = [SCNBillboardConstraint()]
        
        return galaxy
    }
    
    //New orb creation routine

    private func createAuraNode() -> SCNNode {
        let auraHolder = SCNNode()
        auraHolder.name = "aura"

        // 1. Create the glowing core
        let core = SCNNode(geometry: SCNSphere(radius: 0.35))
        let coreMaterial = SCNMaterial()
        coreMaterial.diffuse.contents = UIColor.cyan
        coreMaterial.emission.contents = UIColor.cyan
        coreMaterial.emission.intensity = 2.0 // Make it glow intensely
        core.geometry?.materials = [coreMaterial]
        auraHolder.addChildNode(core)

        // 2. Create the pulsing outer halo
        let halo = SCNNode(geometry: SCNSphere(radius: 0.6))
        let haloMaterial = SCNMaterial()
        // Using systemMint for a modern, vibrant feel
        haloMaterial.diffuse.contents = UIColor.systemMint.withAlphaComponent(0.3)
        haloMaterial.emission.contents = UIColor.systemMint
        haloMaterial.emission.intensity = 1.0
        haloMaterial.isDoubleSided = true
        halo.geometry?.materials = [haloMaterial]
        
        // Add a pulsing animation to the halo
        let pulseOut = SCNAction.scale(to: 1.2, duration: 1.0)
        let pulseIn = SCNAction.scale(to: 1.0, duration: 1.0)
        pulseOut.timingMode = .easeInEaseOut
        pulseIn.timingMode = .easeInEaseOut
        let pulseSequence = SCNAction.sequence([pulseOut, pulseIn])
        halo.runAction(SCNAction.repeatForever(pulseSequence))
        auraHolder.addChildNode(halo)

        // 3. Add a particle trail effect
        let trail = SCNParticleSystem()
        trail.particleImage = UIImage(systemName: "sparkle")
        trail.birthRate = 100
        trail.particleSize = 0.08
        trail.particleColor = .cyan
        trail.particleLifeSpan = 0.5
        trail.emitterShape = SCNSphere(radius: 0.4)
        trail.particleVelocity = 1.0
        auraHolder.addParticleSystem(trail)

        return auraHolder
    }
}
