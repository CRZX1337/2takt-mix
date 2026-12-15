//
//  ContainersSheet.swift
//  2takt-mische
//

import SwiftUI

/// The sheet with the saved canisters and tanks, each with its fill level.
struct ContainersSheet: View {
    let store: ContainerStore
    let onFill: (Double) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var newName = ""
    @State private var newCapacity = ""
    @State private var addIssue: ContainerStore.Issue?
    @State private var editing: Container?
    @State private var editName = ""
    @State private var editIssue: ContainerStore.Issue?
    @State private var deleting: Container?
    @State private var feedbackTick = 0

    @FocusState private var field: Field?

    private enum Field: Hashable {
        case newName
        case newCapacity
        case editName
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    addFields
                    hint
                    rows
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 32)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)
        }
        .sensoryFeedback(.success, trigger: feedbackTick)
        .confirmationDialog(
            "Behälter löschen?",
            isPresented: Binding(
                get: { deleting != nil },
                set: { if !$0 { deleting = nil } }
            ),
            presenting: deleting
        ) { item in
            Button("Löschen", role: .destructive) {
                remove(item)
            }
            Button("Abbrechen", role: .cancel) {
                deleting = nil
            }
        } message: { item in
            Text("„\(item.name)“ verschwindet aus der Liste.")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center) {
            Text("Behälter")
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

    // MARK: - Adding

    private var canAdd: Bool {
        !newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !newCapacity.isEmpty
    }

    private var addFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Eigener Behälter")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            HStack(spacing: 8) {
                nameInput($newName, placeholder: "Name", focus: .newName)
                capacityInput($newCapacity, focus: .newCapacity)
                    .frame(width: 104)
                addButton
            }

            if let addIssue {
                Label(addIssue.message, systemImage: "exclamationmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(Theme.labelAccent(for: scheme))
                    .padding(.horizontal, 4)
                    .transition(.opacity)
            }
        }
        .animation(.snappy(duration: 0.25), value: addIssue)
        .onChange(of: newName) { _, _ in addIssue = nil }
        .onChange(of: newCapacity) { _, _ in addIssue = nil }
    }

    private var addButton: some View {
        Button {
            add()
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(Theme.accentFill).interactive(), in: .circle)
        .disabled(!canAdd)
        .opacity(canAdd ? 1 : 0.45)
        .animation(.snappy(duration: 0.2), value: canAdd)
        .accessibilityLabel("Behälter hinzufügen")
    }

    private var hint: some View {
        Label {
            Text("Tippe auf einen Behälter, um seine restliche Menge in den Rechner zu übernehmen.")
                .font(.caption)
        } icon: {
            Image(systemName: "fuelpump.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.labelAccent(for: scheme))
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    // MARK: - The containers

    private var rows: some View {
        VStack(spacing: 10) {
            if store.containers.isEmpty {
                Text("Noch keine Behälter. Lege oben einen an.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 24)
            }

            ForEach(store.containers) { item in
                row(for: item)
            }
        }
        .animation(.snappy(duration: 0.28), value: store.containers.map(\.id))
        .animation(.snappy(duration: 0.28), value: editing)
    }

    @ViewBuilder
    private func row(for item: Container) -> some View {
        if editing?.id == item.id {
            renameFields(for: item)
        } else {
            containerCard(for: item)
        }
    }

    private func containerCard(for item: Container) -> some View {
        let remaining = item.remaining
        let canFill = remaining > 0.0001
        let percent = Int((item.level * 100).rounded())

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button {
                    fill(item)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "fuelpump.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.labelAccent(for: scheme))
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.name)
                                .font(.system(.headline, design: .rounded).weight(.bold))
                                .lineLimit(1)
                            Text("Kapazität \(litresText(item.capacity)) L")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        Spacer(minLength: 6)

                        Text(canFill ? "\(litresText(remaining)) L" : "Leer")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(canFill ? Theme.labelAccent(for: scheme) : Color.secondary)
                            .contentTransition(.numericText())
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(!canFill)
                .accessibilityLabel("\(item.name), \(litresText(remaining)) Liter übrig")
                .accessibilityHint("Übernimmt die restliche Menge in den Rechner")

                rowButton(symbol: "pencil", label: "\(item.name) umbenennen") {
                    beginEdit(item)
                }
                rowButton(symbol: "trash", label: "\(item.name) löschen", destructive: true) {
                    deleting = item
                }
            }

            HStack(spacing: 10) {
                Slider(value: levelBinding(for: item), in: 0...1)
                    .tint(Theme.accent)
                    .accessibilityLabel("Füllstand \(item.name)")
                    .accessibilityValue("\(percent) Prozent")

                Text("\(percent) %")
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 42, alignment: .trailing)
            }
        }
        .padding(14)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }

    private func rowButton(
        symbol: String,
        label: String,
        destructive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(destructive ? Color.red.opacity(0.85) : Color.primary.opacity(0.55))
                .frame(width: 32, height: 32)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func levelBinding(for item: Container) -> Binding<Double> {
        Binding(
            get: { store.container(id: item.id)?.level ?? item.level },
            set: { store.setLevel($0, for: item.id) }
        )
    }

    // MARK: - Renaming

    private func renameFields(for item: Container) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            nameInput($editName, placeholder: "Name", focus: .editName)

            HStack(spacing: 10) {
                if let editIssue {
                    Label(editIssue.message, systemImage: "exclamationmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(Theme.labelAccent(for: scheme))
                        .transition(.opacity)
                }

                Spacer(minLength: 4)

                Button("Abbrechen") {
                    endEdit()
                }
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
                .buttonStyle(.plain)

                Button("Sichern") {
                    commitEdit(item)
                }
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(Theme.labelAccent(for: scheme))
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)
        }
        .animation(.snappy(duration: 0.25), value: editIssue)
        .onChange(of: editName) { _, _ in editIssue = nil }
    }

    // MARK: - Fields

    private func nameInput(_ text: Binding<String>, placeholder: String, focus: Field) -> some View {
        TextField(placeholder, text: text)
            .font(.system(.subheadline, design: .rounded).weight(.medium))
            .focused($field, equals: focus)
            .submitLabel(.done)
            .onSubmit { field = nil }
            .onChange(of: text.wrappedValue) { _, value in
                if value.count > ContainerStore.nameLength {
                    text.wrappedValue = String(value.prefix(ContainerStore.nameLength))
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .glassEffect(.regular.interactive(), in: .capsule)
    }

    private func capacityInput(_ text: Binding<String>, focus: Field) -> some View {
        HStack(spacing: 4) {
            TextField("5", text: text)
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .keyboardType(.decimalPad)
                .focused($field, equals: focus)
                .onChange(of: text.wrappedValue) { _, value in
                    let cleaned = String(value.filter { $0.isNumber || $0 == "," || $0 == "." }.prefix(6))
                    if cleaned != value {
                        text.wrappedValue = cleaned
                    }
                }

            Text("L")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    // MARK: - Actions

    private func add() {
        guard let capacity = MixFormat.parse(newCapacity) else {
            addIssue = .capacityOutOfRange
            return
        }
        let issue = store.add(name: newName, capacity: capacity)
        addIssue = issue
        guard issue == nil else { return }

        withAnimation(.snappy(duration: 0.28)) {
            newName = ""
            newCapacity = ""
        }
        field = nil
        feedbackTick += 1
    }

    private func beginEdit(_ item: Container) {
        withAnimation(.snappy(duration: 0.28)) {
            editing = item
            editName = item.name
            editIssue = nil
        }
        field = .editName
    }

    private func endEdit() {
        withAnimation(.snappy(duration: 0.28)) {
            editing = nil
            editIssue = nil
        }
        field = nil
    }

    private func commitEdit(_ item: Container) {
        let issue = store.rename(item.id, to: editName)
        guard issue == nil else {
            editIssue = issue
            return
        }
        endEdit()
        feedbackTick += 1
    }

    private func fill(_ item: Container) {
        let litres = item.remaining
        guard litres > 0.0001 else { return }
        onFill(litres)
        dismiss()
    }

    private func remove(_ item: Container) {
        withAnimation(.snappy(duration: 0.28)) {
            store.delete(item.id)
            if editing?.id == item.id {
                editing = nil
            }
        }
        deleting = nil
        feedbackTick += 1
    }

    private func litresText(_ value: Double) -> String {
        value.formatted(
            .number
                .locale(Locale(identifier: "de_DE"))
                .grouping(.never)
                .precision(.fractionLength(0...2))
        )
    }
}

#Preview {
    ContainersSheet(store: ContainerStore(), onFill: { _ in })
}
