//
//  MainScreen.swift
//  2takt-mische
//

import SwiftUI

struct MainScreen: View {
    @State private var model = PremixModel()
    @State private var store = RatioStore()
    @State private var containers = ContainerStore()
    @State private var history = MixHistoryStore()
    @State private var showsRatios = false
    @State private var showsContainers = false
    @State private var showsHistory = false
    @State private var showsTable = false
    @State private var justSaved = false
    @State private var savedTick = 0
    /// What is typed on the keypad. Empty means the field shows the stored amount.
    @State private var entry = ""
    /// Which stepper button is held, so the two circles can merge while it is.
    @State private var steppingKey: Int?

    @Environment(\.colorScheme) private var scheme

    /// The backdrop stops drifting while a sheet covers it.
    private var showsSheet: Bool {
        showsRatios || showsContainers || showsHistory || showsTable
    }

    var body: some View {
        ZStack {
            Backdrop(paused: showsSheet)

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
        .sensoryFeedback(.selection, trigger: model.amount)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: model.direction)
        .sensoryFeedback(.selection, trigger: model.unitSystem)
        .sensoryFeedback(.selection, trigger: model.usesMillilitres)
        .sensoryFeedback(.success, trigger: savedTick)
        .task(id: savedTick) {
            guard savedTick > 0 else { return }
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            withAnimation(Theme.spring) {
                justSaved = false
            }
        }
        .sheet(isPresented: $showsRatios) {
            ManageRatiosSheet(store: store, selection: model.ratio) { ratio in
                entry = ""
                model.setRatio(ratio)
            }
            .presentationBackground { Backdrop() }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showsContainers) {
            ContainersSheet(store: containers) { litres in
                entry = ""
                withAnimation(Theme.spring) {
                    model.fillFuel(litres: litres)
                }
            }
            .presentationBackground { Backdrop() }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showsHistory) {
            HistorySheet(store: history, ratios: store) { record in
                entry = ""
                withAnimation(Theme.spring) {
                    model.setRatio(record.ratio)
                    model.fillFuel(litres: record.fuelLitres)
                }
            }
            .presentationBackground { Backdrop() }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showsTable) {
            OilTableSheet(ratios: store, selection: model.ratio) { ratio, litres in
                entry = ""
                withAnimation(Theme.spring) {
                    model.setRatio(ratio)
                    model.fillFuel(litres: litres)
                }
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

            GlassEffectContainer(spacing: 5) {
                HStack(spacing: 8) {
                    tableButton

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
                }
            }
            .layoutPriority(1)
        }
    }

    private var tableButton: some View {
        Button {
            showsTable = true
        } label: {
            Image(systemName: "tablecells")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 36, height: 36)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel("Öl-Tabelle")
    }

    // MARK: - Amount

    private var amountField: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: model.direction == .fuelToOil ? "fuelpump.fill" : "drop.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.labelAccent(for: scheme))
                    .contentTransition(.symbolEffect(.replace))

                Text(model.direction == .fuelToOil ? "Benzin" : "Öl")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)
                    .contentTransition(.interpolate)

                Spacer(minLength: 8)

                GlassEffectContainer(spacing: 5) {
                    HStack(spacing: 8) {
                        containersButton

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
                }
            }
            .animation(Theme.spring, value: model.direction)

            HStack(alignment: .lastTextBaseline, spacing: 0) {
                Text(displayedAmount)
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .tracking(-1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .contentTransition(.numericText(value: model.amount))
                    .animation(Theme.snap, value: displayedAmount)
                    .overlay(alignment: .bottom) {
                        Capsule()
                            .fill(Theme.labelAccent(for: scheme))
                            .frame(height: 3)
                            .offset(y: 3)
                            .opacity(entry.isEmpty ? 0 : 1)
                            .animation(Theme.snap, value: entry.isEmpty)
                    }

                Text(model.inputUnit.symbol)
                    .font(.system(.title3, design: .rounded).weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 6)
                    .contentTransition(.interpolate)

                Spacer(minLength: 10)

                stepper
            }
        }
        .animation(Theme.spring, value: model.inputUnit)
    }

    private var containersButton: some View {
        Button {
            showsContainers = true
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "fuelpump.fill")
                    .font(.system(size: 11, weight: .bold))
                Text("Behälter")
                    .font(.system(.caption, design: .rounded).weight(.semibold))
            }
            .foregroundStyle(Theme.labelAccent(for: scheme))
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .accessibilityLabel("Behälter")
    }

    private var stepper: some View {
        GlassEffectContainer(spacing: steppingKey == nil ? 4 : 18) {
            HStack(spacing: 8) {
                stepButton(symbol: "minus", label: "Weniger", id: 0) {
                    entry = ""
                    model.step(by: -1)
                }
                stepButton(symbol: "plus", label: "Mehr", id: 1) {
                    entry = ""
                    model.step(by: 1)
                }
            }
        }
        .animation(Theme.merge, value: steppingKey)
    }

    private func stepButton(
        symbol: String,
        label: String,
        id: Int,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 42, height: 42)
                .contentShape(.circle)
        }
        .buttonStyle(GlassPressButtonStyle { pressed in
            if pressed {
                steppingKey = id
            } else if steppingKey == id {
                steppingKey = nil
            }
        })
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel(label)
    }

    // MARK: - Result

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: model.direction == .fuelToOil ? "drop.fill" : "fuelpump.fill")
                        .foregroundStyle(Theme.labelAccent(for: scheme))
                        .contentTransition(.symbolEffect(.replace))

                    Text(model.direction == .fuelToOil ? "Öl dazugeben" : "Benzin dazugeben")
                        .contentTransition(.interpolate)
                }
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
                .animation(Theme.spring, value: model.direction)

                Spacer(minLength: 4)

                historyButton
                flipButton
            }

            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text(model.resultText)
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .tracking(-0.5)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .foregroundStyle(Theme.labelAccent(for: scheme))
                    .contentTransition(.numericText(value: model.resultValue))
                    .animation(Theme.spring, value: model.resultValue)

                Text(model.resultUnit.symbol)
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)
                    .contentTransition(.interpolate)
                    .animation(Theme.spring, value: model.resultUnit)
            }

            Text(mixSummary)
                .font(.footnote)
                .foregroundStyle(.tertiary)
                .contentTransition(.interpolate)
                .animation(Theme.snap, value: mixSummary)

            confirmButton
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .glassEffect(
            .regular.tint(Theme.accent.opacity(scheme == .dark ? 0.15 : 0.09)),
            in: .rect(cornerRadius: 28)
        )
        .animation(Theme.spring, value: model.direction)
    }

    private var flipButton: some View {
        Button {
            entry = ""
            withAnimation(Theme.spring) {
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

    private var historyButton: some View {
        Button {
            showsHistory = true
        } label: {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.labelAccent(for: scheme))
                .frame(width: 30, height: 30)
                .background(
                    Circle()
                        .fill(Theme.accent.opacity(scheme == .dark ? 0.22 : 0.15))
                )
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Verlauf")
    }

    private var canConfirm: Bool {
        model.fuelLitres > 0 && model.oilMillilitres > 0
    }

    private var confirmButton: some View {
        Button {
            confirmMix()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: justSaved ? "checkmark" : "bookmark")
                    .contentTransition(.symbolEffect(.replace))

                Text(justSaved ? "Gespeichert" : "Gemisch merken")
                    .contentTransition(.interpolate)
            }
            .font(.system(.subheadline, design: .rounded).weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .contentShape(.capsule)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.capsule)
        .tint(Theme.accentFill)
        .disabled(!canConfirm)
        .opacity(canConfirm ? 1 : 0.45)
        .animation(Theme.spring, value: justSaved)
        .animation(Theme.spring, value: canConfirm)
        .accessibilityLabel(justSaved ? "Gemisch gespeichert" : "Gemisch merken")
    }

    private func confirmMix() {
        guard canConfirm else { return }
        history.confirm(
            ratio: model.ratio,
            fuelLitres: model.fuelLitres,
            oilMillilitres: model.oilMillilitres
        )
        savedTick += 1
        withAnimation(Theme.spring) {
            justSaved = true
        }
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

