//
//  HighScore.swift
//  AuraRunner-2
//
//  Created by Gomathy G on 6/27/25.
//


//
//  HighScore.swift
//  Aura Runner
//

import Foundation

struct HighScore: Codable, Identifiable {
    let id: UUID
    var playerName: String
    var score: Int
    let date: Date
}
