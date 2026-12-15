//
//  Keypad.swift
//  2takt-mische
//

import SwiftUI

/// The in-app number pad. The keys are glass that merges into one liquid
/// shape around the key held down, and splits apart again on release.
struct Keypad: View {
    let onDigit: (Int) -> Void
    let onComma: () -> Void
    let onDelete: () -> Void

    @State private var held: Key?
    @Namespace private var glass

    private enum Key: Hashable {
        case digit(Int)
        case comma
        case delete
    }

    private static let rows: [[Key]] = [
        [.digit(1), .digit(2), .digit(3)],
        [.digit(4), .digit(5), .digit(6)],
        [.digit(7), .digit(8), .digit(9)],
        [.comma, .digit(0), .delete]
    ]

    var body: some View {
        GlassEffectContainer(spacing: held == nil ? 4 : 18) {
            VStack(spacing: 9) {
                ForEach(Self.rows.indices, id: \.self) { rowIndex in
                    HStack(spacing: 9) {
                        ForEach(Self.rows[rowIndex], id: \.self) { key in
                            keyButton(key)
                        }
                    }
                }
            }
        }
        .animation(Theme.merge, value: held)
        .padding(.horizontal, 18)
        .padding(.top, 6)
        .padding(.bottom, 4)
    }

    private func keyButton(_ key: Key) -> some View {
        Button {
            switch key {
            case .digit(let digit): onDigit(digit)
            case .comma: onComma()
            case .delete: onDelete()
            }
        } label: {
            Group {
                switch key {
                case .digit(let digit):
                    Text(verbatim: "\(digit)")
                case .comma:
                    Text(verbatim: ",")
                case .delete:
                    Image(systemName: "delete.left")
                }
            }
            .font(.system(size: 25, weight: .medium, design: .rounded))
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .contentShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(GlassPressButtonStyle { pressed in
            if pressed {
                held = key
            } else if held == key {
                held = nil
            }
        })
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
        .glassEffectID(key, in: glass)
        .accessibilityLabel(accessibilityLabel(for: key))
    }

    private func accessibilityLabel(for key: Key) -> String {
        switch key {
        case .digit(let digit): return "\(digit)"
        case .comma: return "Komma"
        case .delete: return "Löschen"
        }
    }
}

#Preview {
    ZStack {
        Backdrop()
        VStack {
            Spacer()
            Keypad(onDigit: { _ in }, onComma: {}, onDelete: {})
        }
    }
}
