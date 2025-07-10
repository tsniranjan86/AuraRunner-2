//
//  SettingsManager.swift
//  AR
//
//  Created by Gomathy G on 7/3/25.
//


import Foundation

struct SettingsManager {
    static let musicVolumeKey = "musicVolume"
    static let sfxVolumeKey = "sfxVolume"
    static let hapticsEnabledKey = "hapticsEnabled"

    // Music Volume
    static func saveMusicVolume(_ volume: Float) {
        UserDefaults.standard.set(volume, forKey: musicVolumeKey)
    }

    static func loadMusicVolume() -> Float {
        return UserDefaults.standard.object(forKey: musicVolumeKey) as? Float ?? 0.8
    }

    // SFX Volume
    static func saveSfxVolume(_ volume: Float) {
        UserDefaults.standard.set(volume, forKey: sfxVolumeKey)
    }

    static func loadSfxVolume() -> Float {
        return UserDefaults.standard.object(forKey: sfxVolumeKey) as? Float ?? 1.0
    }
    
    // Haptics
    static func saveHaptics(enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: hapticsEnabledKey)
    }

    static func loadHaptics() -> Bool {
        return UserDefaults.standard.object(forKey: hapticsEnabledKey) as? Bool ?? true
    }
    
    // Reset All Progress
    static func resetAllProgress() {
        // Reset Customization
        CustomizationManager.saveJetModel(.standard)
        CustomizationManager.saveJetSkin(.standard)
        CustomizationManager.saveLaserColor(.green)
        UserDefaults.standard.removeObject(forKey: CustomizationManager.unlockedModelsKey)
        UserDefaults.standard.removeObject(forKey: CustomizationManager.unlockedSkinsKey)
        UserDefaults.standard.removeObject(forKey: CustomizationManager.unlockedLaserColorsKey)
        UserDefaults.standard.removeObject(forKey: CustomizationManager.orbCountKey)
        
        // Reset High Scores
        UserDefaults.standard.removeObject(forKey: HighScoreManager.key)
    }
}
