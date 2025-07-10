//
//  AudioManager.swift
//  AR
//
//  Created by Gomathy G on 7/9/25.
//


import Foundation
import AVFoundation

class AudioManager {
    static let shared = AudioManager()

    private var backgroundMusicPlayer: AVAudioPlayer?
    private var sfxPlayers: [AVAudioPlayer] = []

    private init() {
        // Configure the audio session to allow mixing sounds
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: .mixWithOthers)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to set up audio session: \(error)")
        }
    }

    // MARK: - Music Playback
    func playBackgroundMusic(filename: String) {
        guard let url = Bundle.main.url(forResource: filename, withExtension: nil) else {
            print("Could not find music file: \(filename)")
            return
        }

        do {
            backgroundMusicPlayer = try AVAudioPlayer(contentsOf: url)
            backgroundMusicPlayer?.numberOfLoops = -1 // Loop indefinitely
            backgroundMusicPlayer?.volume = SettingsManager.loadMusicVolume()
            backgroundMusicPlayer?.play()
        } catch {
            print("Could not create music player: \(error)")
        }
    }
    
    func stopBackgroundMusic() {
        backgroundMusicPlayer?.stop()
    }

    // MARK: - Sound Effect Playback
    func playSoundEffect(filename: String) {
        guard let url = Bundle.main.url(forResource: filename, withExtension: nil) else {
            print("Could not find SFX file: \(filename)")
            return
        }

        do {
            let sfxPlayer = try AVAudioPlayer(contentsOf: url)
            sfxPlayer.volume = SettingsManager.loadSfxVolume()
            sfxPlayer.play()
            sfxPlayers.append(sfxPlayer) // Keep a reference to prevent it from being deallocated
        } catch {
            print("Could not create SFX player: \(error)")
        }
    }
    
    // MARK: - Volume Adjustment
    func updateMusicVolume() {
        backgroundMusicPlayer?.volume = SettingsManager.loadMusicVolume()
    }
    
    // You might call this if you want SFX volume to update live, though it's often not necessary.
    func updateSfxVolume() {
        // This is more complex as it would require iterating through active players.
        // For simplicity, we'll have SFX volume set on play.
    }
}