import SwiftUI

/// Colours from the mockups (design B).
enum Theme {
    static let background = Color(hex: 0x0E1116)
    static let card = Color(hex: 0x1C1C1E)
    static let cardRaised = Color(hex: 0x2C2C2E)
    static let secondaryText = Color.white.opacity(0.72)
    static let hairline = Color.white.opacity(0.08)
    static let link = Color(hex: 0x8AB4FF)
    static let danger = Color(hex: 0xFF6961)
}

extension WaveColor {
    var color: Color {
        switch self {
        case .blue: Color(hex: 0x64D2FF)
        case .green: Color(hex: 0x30D158)
        case .yellow: Color(hex: 0xFFD60A)
        case .red: Color(hex: 0xFF453A)
        }
    }

    var label: String {
        switch self {
        case .blue: "Warming up"
        case .green: "Just right"
        case .yellow: "Slow down"
        case .red: "Overboard"
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
