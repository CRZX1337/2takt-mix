//
//  GlassPressButtonStyle.swift
//  2takt-mische
//

import SwiftUI

/// A button style for glass controls: the label sinks a little while it is
/// held, springs back with a bounce, and tells its surroundings when it is
/// pressed, so a `GlassEffectContainer` can let the glass merge around it.
struct GlassPressButtonStyle: ButtonStyle {
    let onPressChange: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        PressBody(configuration: configuration, onPressChange: onPressChange)
    }

    private struct PressBody: View {
        let configuration: ButtonStyleConfiguration
        let onPressChange: (Bool) -> Void

        var body: some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? 0.93 : 1)
                .animation(Theme.bouncy, value: configuration.isPressed)
                .onChange(of: configuration.isPressed) { _, pressed in
                    onPressChange(pressed)
                }
        }
    }
}
