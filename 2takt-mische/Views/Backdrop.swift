//
//  Backdrop.swift
//  2takt-mische
//

import SwiftUI

/// The surface the glass sits on: graphite with a warm glow in dark mode,
/// warm paper with a light peach glow in light mode. The glow drifts slowly,
/// so the glass always has something alive to refract.
struct Backdrop: View {
    /// Stops the drift while something covers the backdrop.
    var paused = false

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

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
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 24.0,
                paused: paused || reduceMotion || scenePhase != .active
            )
        ) { timeline in
            MeshGradient(
                width: 3,
                height: 3,
                points: points(at: timeline.date),
                colors: colors
            )
        }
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

    /// The nine mesh points, with the inner ones drifting slowly in a loop.
    private func points(at date: Date) -> [SIMD2<Float>] {
        let t = reduceMotion ? 0 : date.timeIntervalSinceReferenceDate

        func drift(_ speed: Double, _ phase: Double, _ size: Double) -> Float {
            Float(sin(t * speed + phase) * size)
        }

        return [
            SIMD2<Float>(0, 0),
            SIMD2<Float>(0.5 + drift(0.10, 0.0, 0.06), 0),
            SIMD2<Float>(1, 0),
            SIMD2<Float>(0, 0.5 + drift(0.08, 1.2, 0.07)),
            SIMD2<Float>(
                0.54 + drift(0.12, 2.1, 0.07),
                0.48 + drift(0.09, 0.4, 0.06)
            ),
            SIMD2<Float>(1, 0.55 + drift(0.07, 2.8, 0.06)),
            SIMD2<Float>(0, 1),
            SIMD2<Float>(0.45 + drift(0.11, 4.0, 0.08), 1),
            SIMD2<Float>(1, 1)
        ]
    }
}

#Preview {
    Backdrop()
}
