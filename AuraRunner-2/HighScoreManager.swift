//
//  HighScoreManager.swift
//  Aura Runner
//

import Foundation

struct HighScoreManager {
    static let key = "highScores"
    
    static func loadHighScores() -> [HighScore] {
        if let data = UserDefaults.standard.data(forKey: key) {
            do {
                let scores = try JSONDecoder().decode([HighScore].self, from: data)
                return scores.sorted { $0.score > $1.score }
            } catch {
                print("Failed to decode scores: \(error)")
            }
        }
        return []
    }
    
    static func saveHighScore(playerName: String, score: Int) {
        var scores = loadHighScores()
        
        if let existingScoreIndex = scores.firstIndex(where: { $0.playerName == playerName }) {
            if score > scores[existingScoreIndex].score {
                scores.remove(at: existingScoreIndex)
            } else {
                return
            }
        }
        
        let newScore = HighScore(id: UUID(), playerName: playerName, score: score, date: Date())
        scores.append(newScore)
        
        scores.sort { $0.score > $1.score }
        if scores.count > 10 {
            scores = Array(scores.prefix(10))
        }
        
        do {
            let data = try JSONEncoder().encode(scores)
            UserDefaults.standard.set(data, forKey: key)
        } catch {
            print("Failed to encode scores: \(error)")
        }
    }
    
    static func isHighScore(_ score: Int) -> Bool {
        let scores = loadHighScores()
        if scores.count < 10 {
            return true
        }
        return score > scores.last?.score ?? 0
    }
}

