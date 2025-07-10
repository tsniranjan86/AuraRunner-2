//
//  BadgeType.swift
//  AR
//
//  Created by Gomathy G on 7/4/25.
//


import Foundation

// Defines all possible badges a player can earn
enum BadgeType: String, CaseIterable, Codable {
    case topGun = "Top Gun"
    case orbCollector = "Orb Collector"
    case highFlyer = "High Flyer"
    case vanquisher = "Vanquisher"
    case fullArsenal = "Full Arsenal"
    case survivor = "Survivor"
    
    var title: String {
        return self.rawValue
    }

    var description: String {
        switch self {
        case .topGun:
            return "Destroy 100 total enemy jets."
        case .orbCollector:
            return "Collect 5,000 total orbs."
        case .highFlyer:
            return "Achieve a score of 2,500."
        case .vanquisher:
            return "Defeat 10 bosses."
        case .fullArsenal:
            return "Unlock all jets and maneuvers."
        case .survivor:
            return "Reach level 5 in a single run without respawning."
        }
    }

    var iconName: String {
        switch self {
        case .topGun:
            return "flame.fill"
        case .orbCollector:
            return "star.circle.fill"
        case .highFlyer:
            return "arrow.up.right.circle.fill"
        case .vanquisher:
            return "crown.fill"
        case .fullArsenal:
            return "shippingbox.fill"
        case .survivor:
            return "shield.lefthalf.filled"
        }
    }
    
    var goal: Double {
        switch self {
        case .topGun:
            return 100
        case .orbCollector:
            return 5000
        case .highFlyer:
            return 2500
        case .vanquisher:
            return 10
        case .fullArsenal:
            return Double(JetModel.allCases.count + JetManeuver.allCases.count)
        case .survivor:
            return 5
        }
    }
    
    var reward: Int {
        switch self {
        case .topGun:
            return 250
        case .orbCollector:
            return 500
        case .highFlyer:
            return 300
        case .vanquisher:
            return 750
        case .fullArsenal:
            return 1000
        case .survivor:
            return 600
        }
    }
}

// Represents a player's progress toward a specific badge
struct Badge: Codable, Identifiable {
    let id: BadgeType
    var progress: Double
    var isCompleted: Bool {
        progress >= id.goal
    }
}

// Represents a single daily challenge
struct DailyChallenge: Codable, Identifiable {
    var id = UUID()
    var description: String
    var progress: Double
    var goal: Double
    var reward: Int
    var isCompleted: Bool {
        progress >= goal
    }
}
