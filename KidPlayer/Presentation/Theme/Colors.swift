import SwiftUI

extension Color {
    // MARK: - Primary Colors
    static let kidPlayerPrimary = Color(hex: "2196F3")         // Bright Blue
    static let kidPlayerSecondary = Color(hex: "FF9800")       // Cheerful Orange
    static let kidPlayerTertiary = Color(hex: "4CAF50")        // Friendly Green
    static let kidPlayerAccent = Color(hex: "FFC107")          // Soft Yellow
    static let kidPlayerError = Color(hex: "F44336")           // Gentle Red
    static let kidPlayerSpecial = Color(hex: "9C27B0")         // Happy Purple

    // MARK: - Backgrounds
    static let kidPlayerBackground = Color(hex: "F5F5F5")      // Light Background
    static let kidPlayerSurface = Color.white                   // Surface White

    // MARK: - Containers
    static let kidPlayerPrimaryContainer = Color(hex: "BBDEFB") // Primary Container Blue
    static let kidPlayerOnPrimaryContainer = Color(hex: "0D47A1") // On Primary Container

    // MARK: - Text
    static let kidPlayerTextPrimary = Color(hex: "212121")      // Main text
    static let kidPlayerTextSecondary = Color(hex: "424242")    // Secondary (WCAG AAA 7.9:1)

    // MARK: - Interactive
    static let kidPlayerPlayButton = Color(hex: "66BB6A")       // Play actions
    static let kidPlayerPauseButton = Color(hex: "FFBA00")      // Pause actions

    // MARK: - Error States
    static let kidPlayerErrorContainer = Color(hex: "FFCDD2")
    static let kidPlayerOnErrorContainer = Color(hex: "B71C1C")

    // MARK: - Hex Initializer

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
