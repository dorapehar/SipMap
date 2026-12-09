import SwiftUI

// Central color palette and pin styling helpers used across the app
enum SipTheme {
    static let background = Color(red: 0.96, green: 0.94, blue: 0.90)       // #F5EFE6 warm cream
    static let cardSurface = Color(red: 0.93, green: 0.89, blue: 0.84)      // #EDE3D5 soft latte card
    static let cardElevated = Color(red: 0.98, green: 0.96, blue: 0.94)     // #FAF5EF elevated cream
    static let headerBar = Color(red: 0.62, green: 0.52, blue: 0.42)        // #9E846C warm latte header
    static let tabBar = Color(red: 0.62, green: 0.52, blue: 0.42)           // #9E846C matching tab bar
    static let espresso = Color(red: 0.23, green: 0.15, blue: 0.09)         // #3B2618 primary ink & accent
    static let secondaryText = Color(red: 0.42, green: 0.34, blue: 0.28)    // #6B5747 muted brown

    // Rating-based pin colors (1-5)
    static let pinFiveStar = Color(red: 0.83, green: 0.62, blue: 0.16)      // #D49E29 rich crema gold
    static let pinFourStar = Color(red: 0.78, green: 0.42, blue: 0.24)      // #C76B3D warm terracotta
    static let pinThreeStar = Color(red: 0.66, green: 0.51, blue: 0.31)     // #A8824F caramel roast
    static let pinTwoStar = Color(red: 0.48, green: 0.53, blue: 0.58)       // #7A8794 cool slate
    static let pinOneStar = Color(red: 0.68, green: 0.24, blue: 0.24)       // #AD3D3D muted crimson

    // Maps a cafe's rating to its corresponding map pin color
    static func pinColor(forRating rating: Double) -> Color {
        switch Int(rating.rounded()) {
        case 5:
            return pinFiveStar
        case 4:
            return pinFourStar
        case 3:
            return pinThreeStar
        case 2:
            return pinTwoStar
        case 1:
            return pinOneStar
        default:
            return espresso
        }
    }
}

extension String {
    // Converts a two-letter ISO country code into its flag emoji
    var flagEmoji: String {
        let base: UInt32 = 127_397
        var scalars = String.UnicodeScalarView()
        for scalar in self.uppercased().unicodeScalars {
            if let flagScalar = UnicodeScalar(base + scalar.value) {
                scalars.append(flagScalar)
            }
        }
        // If no country is set, returns globe emoji
        return scalars.isEmpty ? "🌍" : String(scalars)
    }
}
