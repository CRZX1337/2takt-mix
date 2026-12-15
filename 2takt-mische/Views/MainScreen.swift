//
//  MainScreen.swift
//  2takt-mische
//

import SwiftUI

struct MainScreen: View {
    @State private var model = PremixModel()
    @State private var store = RatioStore()
    @State private var showsRatios = false
    /// What is typed on the keypad. Empty means the field shows the stored amount.
    @State private var entry = ""

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Backdrop()

            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        header
                            .padding(.horizontal, 20)
                        amountField
                            .padding(.horizontal, 20)
                        RatioPicker(
                            store: store,
                            selection: model.ratio,
                            action: { ratio in
                                model.setRatio(ratio)
                            },
                            onManage: {
                                showsRatios = true
                            }
                        )
                        .contentMargins(.horizontal, 20, for: .scrollContent)
                        resultCard
                            .padding(.horizontal, 20)
                    }
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .padding(.bottom, 18)
                }
                .scrollBounceBehavior(.basedOnSize)

                Keypad(
                    onDigit: typeDigit,
                    onComma: typeComma,
                    onDelete: deleteCharacter
                )
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
        }
        .sensoryFeedback(.selection, trigger: model.ratio)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: model.direction)
        .sensoryFeedback(.selection, trigger: model.unitSystem)
        .sensoryFeedback(.selection, trigger: model.usesMillilitres)
        .sheet(isPresented: $showsRatios) {
            ManageRatiosSheet(store: store, selection: model.ratio) { ratio in
                entry = ""
                model.setRatio(ratio)
            }
            .presentationBackground { Backdrop() }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Text("Mischungsrechner")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Spacer(minLength: 0)

            GlassSegmented(
                segments: [
                    Segment(value: UnitSystem.metric, label: "Metrisch"),
                    Segment(value: UnitSystem.imperial, label: "US")
                ],
                selection: model.unitSystem
            ) { system in
                entry = ""
                model.setUnitSystem(system)
            }
            .frame(width: 146)
            .layoutPriority(1)
        }
    }

    // MARK: - Amount

    private var amountField: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: model.direction == .fuelToOil ? "fuelpump.fill" : "drop.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.labelAccent(for: scheme))

                Text(model.direction == .fuelToOil ? "Benzin" : "Öl")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer(minLength: 8)

                if model.unitSystem == .metric && model.direction == .fuelToOil {
                    GlassSegmented(
                        segments: [
                            Segment(value: false, label: "Liter"),
                            Segment(value: true, label: "ml")
                        ],
                        selection: model.usesMillilitres
                    ) { flag in
                        entry = ""
                        model.setUsesMillilitres(flag)
                    }
                    .frame(width: 116)
                } else {
                    Text(model.inputUnit.symbol == "ml" ? "Milliliter" : model.inputUnit.symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }

            HStack(alignment: .lastTextBaseline, spacing: 0) {
                Text(displayedAmount)
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.18), value: displayedAmount)
                    .overlay(alignment: .bottom) {
                        Capsule()
                            .fill(Theme.labelAccent(for: scheme))
                            .frame(height: 3)
                            .offset(y: 3)
                            .opacity(entry.isEmpty ? 0 : 1)
                            .animation(.snappy(duration: 0.18), value: entry.isEmpty)
                    }

                Text(model.inputUnit.symbol)
                    .font(.system(.title3, design: .rounded).weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 6)

                Spacer(minLength: 10)

                stepper
            }
        }
    }

    private var stepper: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                stepButton(symbol: "minus", label: "Weniger") {
                    entry = ""
                    model.step(by: -1)
                }
                stepButton(symbol: "plus", label: "Mehr") {
                    entry = ""
                    model.step(by: 1)
                }
            }
        }
    }

    private func stepButton(symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 42, height: 42)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel(label)
    }

    // MARK: - Result

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Label(
                    model.direction == .fuelToOil ? "Öl dazugeben" : "Benzin dazugeben",
                    systemImage: model.direction == .fuelToOil ? "drop.fill" : "fuelpump.fill"
                )
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)

                Spacer(minLength: 4)

                flipButton
            }

            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text(model.resultText)
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .foregroundStyle(Theme.labelAccent(for: scheme))
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.25), value: model.resultText)

                Text(model.resultUnit.symbol)
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Text(mixSummary)
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .glassEffect(
            .regular.tint(Theme.accent.opacity(scheme == .dark ? 0.15 : 0.09)),
            in: .rect(cornerRadius: 28)
        )
    }

    private var flipButton: some View {
        Button {
            entry = ""
            withAnimation(.snappy(duration: 0.3)) {
                model.flip()
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.caption2.weight(.bold))
                Text("Umkehren")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(Theme.labelAccent(for: scheme))
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(
                Capsule(style: .continuous)
                    .fill(Theme.accent.opacity(scheme == .dark ? 0.22 : 0.15))
            )
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Andersherum rechnen")
    }

    /// "1:50 · 2 % · 5 L Benzin", with the user's own name when it has one.
    private var mixSummary: String {
        var parts = ["1:\(model.ratio)"]
        if let label = store.label(for: model.ratio) {
            parts.append(label)
        }
        parts.append(MixFormat.percent(forRatio: model.ratio))
        switch model.direction {
        case .fuelToOil:
            parts.append("\(MixFormat.string(model.fuelLitres, unit: .litre)) L Benzin")
        case .oilToFuel:
            parts.append("\(MixFormat.string(model.oilMillilitres, unit: .millilitre)) ml Öl")
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Entry

    private var displayedAmount: String {
        entry.isEmpty ? model.amountText : entry
    }

    private func typeDigit(_ digit: Int) {
        if entry.isEmpty {
            entry = "\(digit)"
        } else {
            if let comma = entry.firstIndex(of: ",") {
                let decimals = entry.distance(from: entry.index(after: comma), to: entry.endIndex)
                guard decimals < model.inputUnit.fractionDigits else { return }
            } else {
                guard entry.count < 5 else { return }
            }
            entry += "\(digit)"
        }
        commit()
    }

    private func typeComma() {
        guard !entry.contains(",") else { return }
        entry = entry.isEmpty ? "0," : entry + ","
    }

    private func deleteCharacter() {
        guard !entry.isEmpty else {
            model.setAmount(0)
            return
        }
        entry.removeLast()
        commit()
        if entry.isEmpty {
            model.setAmount(0)
        }
    }

    private func commit() {
        guard let value = MixFormat.parse(entry) else { return }
        model.setAmount(value)
    }
}

#Preview {
    MainScreen()
}
