//
//  CustomizationManager.swift
//  AR
//
//  Created by Gomathy G on 6/28/25.
//


//
//  CustomizationManager.swift
//  Aura Runner
//

import Foundation

struct CustomizationManager {
    static let orbCountKey = "orbCount"
    static let jetModelKey = "jetModel"
    static let jetSkinKey = "jetSkin"
    static let laserColorKey = "laserColor"
    static let unlockedModelsKey = "unlockedModels"
    static let unlockedSkinsKey = "unlockedSkins"
    static let unlockedLaserColorsKey = "unlockedLaserColors"
    
    // Orb Management
    static func loadOrbCount() -> Int {
        return UserDefaults.standard.integer(forKey: orbCountKey)
    }
    
    static func addOrbs(_ amount: Int) {
        let currentOrbs = loadOrbCount()
        UserDefaults.standard.set(currentOrbs + amount, forKey: orbCountKey)
    }

    static func spendOrbs(_ amount: Int) {
        let currentOrbs = loadOrbCount()
        UserDefaults.standard.set(currentOrbs - amount, forKey: orbCountKey)
    }
    
    // Jet Model
    static func loadJetModel() -> JetModel {
        if let rawValue = UserDefaults.standard.string(forKey: jetModelKey) {
            return JetModel(rawValue: rawValue) ?? .standard
        }
        return .standard
    }
    
    static func saveJetModel(_ model: JetModel) {
        UserDefaults.standard.set(model.rawValue, forKey: jetModelKey)
    }
    
    static func loadUnlockedModels() -> [JetModel] {
        if let data = UserDefaults.standard.data(forKey: unlockedModelsKey) {
            do {
                return try JSONDecoder().decode([JetModel].self, from: data)
            } catch {
                print("Failed to decode unlocked models")
            }
        }
        return [.standard] // Default model is always unlocked
    }
    
    static func purchaseModel(_ model: JetModel, cost: Int) {
        var unlocked = loadUnlockedModels()
        if !unlocked.contains(model) && loadOrbCount() >= cost {
            spendOrbs(cost)
            unlocked.append(model)
            do {
                let data = try JSONEncoder().encode(unlocked)
                UserDefaults.standard.set(data, forKey: unlockedModelsKey)
            } catch {
                 print("Failed to encode unlocked models")
            }
        }
    }
    
    // Jet Skin
    static func loadJetSkin() -> JetSkin {
        if let rawValue = UserDefaults.standard.string(forKey: jetSkinKey) {
            return JetSkin(rawValue: rawValue) ?? .standard
        }
        return .standard
    }
    
    static func saveJetSkin(_ skin: JetSkin) {
        UserDefaults.standard.set(skin.rawValue, forKey: jetSkinKey)
    }
    
    static func loadUnlockedSkins() -> [JetSkin] {
        if let data = UserDefaults.standard.data(forKey: unlockedSkinsKey) {
            do {
                return try JSONDecoder().decode([JetSkin].self, from: data)
            } catch {
                print("Failed to decode unlocked skins")
            }
        }
        return [.standard]
    }
    
    static func purchaseSkin(_ skin: JetSkin, cost: Int) {
        var unlocked = loadUnlockedSkins()
        if !unlocked.contains(skin) && loadOrbCount() >= cost {
            spendOrbs(cost)
            unlocked.append(skin)
            do {
                let data = try JSONEncoder().encode(unlocked)
                UserDefaults.standard.set(data, forKey: unlockedSkinsKey)
            } catch {
                print("Failed to encode unlocked skins")
            }
        }
    }
    
    // Laser Color
    static func loadLaserColor() -> LaserColor {
        if let rawValue = UserDefaults.standard.string(forKey: laserColorKey) {
            return LaserColor(rawValue: rawValue) ?? .green
        }
        return .green
    }
    
    static func saveLaserColor(_ color: LaserColor) {
        UserDefaults.standard.set(color.rawValue, forKey: laserColorKey)
    }
    
    static func loadUnlockedLaserColors() -> [LaserColor] {
        if let data = UserDefaults.standard.data(forKey: unlockedLaserColorsKey) {
            do {
                return try JSONDecoder().decode([LaserColor].self, from: data)
            } catch {
                print("Failed to decode unlocked laser colors")
            }
        }
        return [.green]
    }
    
    static func purchaseLaserColor(_ color: LaserColor, cost: Int) {
        var unlocked = loadUnlockedLaserColors()
        if !unlocked.contains(color) && loadOrbCount() >= cost {
            spendOrbs(cost)
            unlocked.append(color)
            do {
                let data = try JSONEncoder().encode(unlocked)
                UserDefaults.standard.set(data, forKey: unlockedLaserColorsKey)
            } catch {
                print("Failed to encode unlocked laser colors")
            }
        }
    }
}
