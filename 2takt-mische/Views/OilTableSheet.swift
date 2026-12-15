//
//  OilTableSheet.swift
//  2takt-mische
//

import SwiftUI

/// A reference table: the oil in millilitres for every ratio at the usual fuel amounts.
struct OilTableSheet: View {
    let ratios: RatioStore
    let selection: Int
    let onPick: (Int, Double) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    private static let fuelAmounts = [1, 2, 3, 5, 10, 15, 20]
    private let ratioWidth: CGFloat = 78
    private let cellWidth: CGFloat = 58

    var body: some View {
        VStack(spacing: 0) {
            header
            caption

            ScrollView {
                table
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center) {
            Text("Öl-Tabelle")
                .font(.system(.title3, design: .rounded).weight(.bold))

            Spacer(minLength: 12)

            Button {
                dismiss()
            } label: {
                Text("Fertig")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .capsule)
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 4)
    }

    private var caption: some View {
        Text("Öl in ml für Benzin in Litern. Tippe eine Zelle, um Mischung und Menge in den Rechner zu übernehmen.")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
    }

    // MARK: - Table

    private var table: some View {
        ScrollView(.horizontal) {
            VStack(spacing: 0) {
                headerRow

                ForEach(Array(ratios.manageValues.enumerated()), id: \.element) { index, ratio in
                    if index > 0 {
                        Rectangle()
                            .fill(Color.primary.opacity(0.07))
                            .frame(height: 1)
                    }
                    row(for: ratio)
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .glassEffect(.regular, in: .rect(cornerRadius: 26))
        }
        .scrollIndicators(.hidden)
    }

    private var headerRow: some View {
        HStack(spacing: 0) {
            Text("Verhältnis")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 10)
                .frame(width: ratioWidth, alignment: .leading)

            ForEach(Self.fuelAmounts, id: \.self) { litres in
                Text("\(litres) L")
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: cellWidth, height: 30)
            }
        }
    }

    private func row(for ratio: Int) -> some View {
        let isCurrent = ratio == selection
        return ZStack {
            if isCurrent {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.accent.opacity(scheme == .dark ? 0.22 : 0.14))
            }

            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("1:\(ratio)")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(isCurrent ? Theme.labelAccent(for: scheme) : Color.primary)

                    Text(MixFormat.percent(forRatio: ratio))
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(isCurrent ? Theme.labelAccent(for: scheme) : Color.secondary)
                }
                .padding(.leading, 10)
                .frame(width: ratioWidth, alignment: .leading)

                ForEach(Self.fuelAmounts, id: \.self) { litres in
                    cell(ratio: ratio, litres: litres, isCurrent: isCurrent)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func cell(ratio: Int, litres: Int, isCurrent: Bool) -> some View {
        let text = oilText(ratio: ratio, litres: litres)
        return Button {
            pick(ratio: ratio, litres: Double(litres))
        } label: {
            Text(text)
                .font(.system(.subheadline, design: .rounded).weight(isCurrent ? .bold : .medium))
                .monospacedDigit()
                .foregroundStyle(isCurrent ? Theme.labelAccent(for: scheme) : Color.primary.opacity(0.82))
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .frame(width: cellWidth, height: 46)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("1 zu \(ratio), \(litres) Liter Benzin: \(text) Milliliter Öl")
        .accessibilityHint("Übernimmt Mischung und Menge in den Rechner")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    // MARK: - Helpers

    private func oilText(ratio: Int, litres: Int) -> String {
        let oil = Double(litres) * 1000 / Double(ratio)
        return MixFormat.string(oil, unit: .millilitre)
    }

    private func pick(ratio: Int, litres: Double) {
        onPick(ratio, litres)
        dismiss()
    }
}

#Preview {
    OilTableSheet(ratios: RatioStore(), selection: 50, onPick: { _, _ in })
}
