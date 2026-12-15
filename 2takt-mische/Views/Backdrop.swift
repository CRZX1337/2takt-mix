//
//  Backdrop.swift
//  2takt-mische
//

import SwiftUI

/// The surface the glass sits on: graphite with a warm glow in dark mode,
/// warm paper with a light peach glow in light mode.
struct Backdrop: View {
    @Environment(\.colorScheme) private var scheme

    private var colors: [Color] {
        scheme == .dark
            ? [
                Color(hex: 0x0D0F13), Color(hex: 0x14181E), Color(hex: 0x1A1512),
                Color(hex: 0x101318), Color(hex: 0x1C2129), Color(hex: 0x3F2210),
                Color(hex: 0x0B0D10), Color(hex: 0x22180F), Color(hex: 0x6A3210)
            ]
            : [
                Color(hex: 0xFAF8F5), Color(hex: 0xF1EEE8), Color(hex: 0xF8EFE5),
                Color(hex: 0xF4F1EB), Color(hex: 0xEAE6DE), Color(hex: 0xF9E1CB),
                Color(hex: 0xF1EDE6), Color(hex: 0xF5E8D9), Color(hex: 0xFAD9BA)
            ]
    }

    var body: some View {
        MeshGradient(
            width: 3,
            height: 3,
            points: [
                [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                [0.0, 0.5], [0.55, 0.5], [1.0, 0.55],
                [0.0, 1.0], [0.45, 1.0], [1.0, 1.0]
            ],
            colors: colors
        )
        .overlay {
            // A faint grain keeps the large flat mesh from banding.
            Rectangle()
                .fill(
                    scheme == .dark
                        ? Color.black.opacity(0.12)
                        : Color.white.opacity(0.06)
                )
                .blendMode(.overlay)
                .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}

#Preview {
    Backdrop()
}
