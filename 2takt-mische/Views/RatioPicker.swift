//
//  RatioPicker.swift
//  2takt-mische
//

import SwiftUI

/// The row of premix ratios as glass chips: the starred ones first, then the
/// presets and the user's own, each with its oil share.
struct RatioPicker: View {
    let store: RatioStore
    let selection: Int
    let action: (Int) -> Void
    let onManage: () -> Void

    @State private var held: Int?
    @Namespace private var glass

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView(.horizontal) {
            GlassEffectContainer(spacing: held == nil ? 4 : 16) {
                HStack(spacing: 8) {
                    ForEach(store.pickerValues, id: \.self) { ratio in
                        chip(for: ratio)
                    }
                    manageChip
                }
                .padding(.vertical, 2)
            }
            .animation(Theme.merge, value: held)
            .animation(Theme.spring, value: store.pickerValues)
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }

    private func chip(for ratio: Int) -> some View {
        let isSelected = ratio == selection
        let isFavourite = store.isFavourite(ratio)
        return Button {
            action(ratio)
        } label: {
            VStack(spacing: 0) {
                HStack(spacing: 3) {
                    if isFavourite {
                        Image(systemName: "star.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(isSelected ? Theme.labelAccent(for: scheme) : Theme.accent)
                            .transition(.scale(scale: 0.4).combined(with: .opacity))
                    }
                    Text("1:\(ratio)")
                        .font(.system(.headline, design: .rounded).weight(isSelected ? .bold : .medium))
                        .monospacedDigit()
                }
                Text(MixFormat.percent(forRatio: ratio))
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .opacity(0.8)
            }
            .foregroundStyle(isSelected ? Theme.labelAccent(for: scheme) : Color.primary.opacity(0.68))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .contentShape(.capsule)
        }
        .buttonStyle(GlassPressButtonStyle { pressed in
            if pressed {
                held = ratio
            } else if held == ratio {
                held = nil
            }
        })
        .glassEffect(
            isSelected
                ? .regular.tint(Theme.accent.opacity(scheme == .dark ? 0.42 : 0.30)).interactive()
                : .regular.interactive(),
            in: .capsule
        )
        .glassEffectID(ratio, in: glass)
        .scaleEffect(isSelected ? 1.0 : 0.96)
        .animation(Theme.bouncy, value: selection)
        .animation(Theme.spring, value: store.favourites)
        .accessibilityLabel(accessibilityLabel(for: ratio))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var manageChip: some View {
        Button {
            onManage()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 12, weight: .bold))
                Text("Verwalten")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
            }
            .foregroundStyle(Theme.labelAccent(for: scheme))
            .padding(.horizontal, 14)
            .padding(.vertical, 16)
            .contentShape(.capsule)
        }
        .buttonStyle(GlassPressButtonStyle { _ in })
        .glassEffect(.regular.interactive(), in: .capsule)
        .glassEffectID("manage", in: glass)
        .accessibilityLabel("Mischungen verwalten")
    }

    private func accessibilityLabel(for ratio: Int) -> String {
        var parts = ["Mischung 1 zu \(ratio)", MixFormat.percent(forRatio: ratio)]
        if let label = store.label(for: ratio) {
            parts.append(label)
        }
        if store.isFavourite(ratio) {
            parts.append("Favorit")
        }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    ZStack {
        Backdrop()
        RatioPicker(store: RatioStore(), selection: 50, action: { _ in }, onManage: {})
            .padding()
    }
}
