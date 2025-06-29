//
//  Constants.swift
//  Aura Runner
//

import Foundation

// Define physics categories for collision detection.
struct PhysicsCategory {
    static let player      = 1 << 0 // Binary 00000001
    static let obstacle    = 1 << 1 // Binary 00000010
    static let aura        = 1 << 2 // Binary 00000100
    static let playerLaser = 1 << 3 // Binary 00001000
    static let enemyLaser  = 1 << 4 // Binary 00010000
    static let powerUp     = 1 << 5 // Binary 00100000
    static let boss        = 1 << 6 // Binary 01000000
}
