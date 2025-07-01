//
//  Customization.swift
//  Aura Runner
//

import Foundation
import SwiftUI

enum JetModel: String, CaseIterable, Codable {
    case standard = "Standard"
    case interceptor = "Interceptor"
    case goliath = "Goliath"
    case stealth = "Stealth"
    case f3 = "F3"

    var displayName: String {
        return self.rawValue
    }

    var abilityDescription: String {
        switch self {
        case .standard:
            return "The Default choice."
        case .interceptor:
            return "A faster and more agile."
        case .goliath:
            return "Starts with an extra heart."
        case .stealth:
            return "More difficult for enemies to target."
        case .f3:
            return "Interceptor speed with a triple-shot laser."
        }
    }

    var cost: Int {
        switch self {
        case .standard:
            return 0
        case .interceptor:
            return 500
        case .goliath:
            return 750
        case .stealth:
            return 1000
        case .f3:
            return 1250
        }
    }
}

enum JetSkin: String, CaseIterable, Codable {
    case standard = "Default"
    case red = "Red"
    case blue = "Blue"
    case green = "Green"
    case cyan = "Cyan"
    case patriot = "Patriot"
    
    var color: UIColor {
        switch self {
        case .standard: return .darkGray
        case .red: return .red
        case .blue: return .blue
        case .green: return .green
        case .cyan: return .cyan
        case .patriot: return .white
        }
    }
}

enum LaserColor: String, CaseIterable, Codable {
    case green = "Green"
    case yellow = "Yellow"
    case pink = "Pink"
    case magenta = "Magenta"
    case cyan = "Cyan"
    case freedom = "Freedom"
    
    var color: UIColor {
        switch self {
        case .green: return .green
        case .yellow: return .yellow
        case .pink: return .systemPink
        case .magenta: return .magenta
        case .cyan: return .cyan
        case .freedom: return UIColor(red: 0.3, green: 0.8, blue: 1.0, alpha: 1.0)
        }
    }
}

enum JetManeuver: String, CaseIterable, Codable {
    case barrelRoll = "Barrel Roll"
    case flip = "Flip"
    case loop = "Loop"
    case hammerhead = "Hammerhead"

    var displayName: String {
        return self.rawValue
    }

    var abilityDescription: String {
        switch self {
        case .barrelRoll:
            return "A classic evasive roll."
        case .flip:
            return "A quick backflip."
        case .loop:
            return "A full vertical loop."
        case .hammerhead:
            return "A stall and pivot maneuver."
        }
    }

    var cost: Int {
        switch self {
        case .barrelRoll:
            return 250
        case .flip:
            return 300
        case .loop:
            return 400
        case .hammerhead:
            return 500
        }
    }
}

