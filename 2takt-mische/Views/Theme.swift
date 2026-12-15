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
