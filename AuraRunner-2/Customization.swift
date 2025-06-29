//
//  Customization.swift
//  Aura Runner
//

import Foundation
import SwiftUI

enum JetModel: String, CaseIterable, Codable {
    case standard = "Standard"
    case interceptor = "Interceptor"
}

enum JetSkin: String, CaseIterable, Codable {
    case standard = "Default"
    case red = "Red"
    case blue = "Blue"
    case green = "Green"
    
    var color: UIColor {
        switch self {
        case .standard: return .darkGray
        case .red: return .red
        case .blue: return .blue
        case .green: return .green
        }
    }
}

enum LaserColor: String, CaseIterable, Codable {
    case green = "Green"
    case yellow = "Yellow"
    case pink = "Pink"
    
    var color: UIColor {
        switch self {
        case .green: return .green
        case .yellow: return .yellow
        case .pink: return .systemPink
        }
    }
}

