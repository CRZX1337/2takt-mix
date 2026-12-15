//
//  Theme.swift
//  2takt-mische
//

import SwiftUI

enum Theme {
    /// Signal orange — the one accent of the app.
    static let accent = Color(red: 0.96, green: 0.44, blue: 0.07)

    /// The accent as a filled surface behind white text.
    static let accentFill = Color(red: 0.93, green: 0.40, blue: 0.04)

    /// The accent, darkened in light mode so it still reads as small text.
    static func labelAccent(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 1.0, green: 0.66, blue: 0.34)
            : Color(red: 0.68, green: 0.24, blue: 0.01)
    }

    // MARK: - Motion

    /// The spring for most movements.
    static let spring = Animation.spring(response: 0.36, dampingFraction: 0.80)

    /// A livelier spring for small things that pop.
    static let bouncy = Animation.spring(response: 0.34, dampingFraction: 0.62)

    /// Short and crisp, for rolling digits and small state changes.
    static let snap = Animation.snappy(duration: 0.22, extraBounce: 0.02)

    /// Slow and smooth, for glass that merges and splits again.
    static let merge = Animation.spring(response: 0.42, dampingFraction: 0.74)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
