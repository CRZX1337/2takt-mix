//
//  ManageRatiosSheet.swift
//  2takt-mische
//

import SwiftUI

/// The sheet for the user's own ratios and the starred favourites.
struct ManageRatiosSheet: View {
    let store: RatioStore
    let selection: Int
    let onSelect: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var newRatio = ""
    @State private var newLabel = ""
    @State private var addIssue: RatioStore.Issue?
    @State private var editing: CustomRatio?
    @State private var editRatio = ""
    @State private var editLabel = ""
    @State private var editIssue: RatioStore.Issue?
    @State private var deleting: CustomRatio?

    @FocusState private var field: Field?

    private enum Field: Hashable {
        case newRatio
        case newLabel
        case editRatio
        case editLabel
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
        .sensoryFeedback(.selection, trigger: store.favourites)
        .sensoryFeedback(.success, trigger: store.custom)
        .confirmationDialog(
            "Mischung löschen?",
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
            Text("1:\(item.value) verschwindet aus der Leiste.")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center) {
            Text("Mischungen")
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

    private var addFields: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Eigene Mischung")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            HStack(spacing: 8) {
                ratioInput($newRatio, placeholder: "37", focus: .newRatio)
                    .frame(width: 98)
                nameInput($newLabel, placeholder: "Name (optional)", focus: .newLabel)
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
        .onChange(of: newRatio) { _, _ in addIssue = nil }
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
        .disabled(newRatio.isEmpty)
        .opacity(newRatio.isEmpty ? 0.45 : 1)
        .animation(.snappy(duration: 0.2), value: newRatio.isEmpty)
        .accessibilityLabel("Mischung hinzufügen")
    }

    private var hint: some View {
        Label {
            Text("Tippe auf den Stern, um bis zu vier Mischungen vorn in der Leiste anzuheften.")
                .font(.caption)
        } icon: {
            Image(systemName: "star")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.labelAccent(for: scheme))
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    // MARK: - The ratios

    private var rows: some View {
        VStack(spacing: 8) {
            ForEach(store.manageValues, id: \.self) { ratio in
                row(for: ratio)
            }
        }
        .animation(.snappy(duration: 0.28), value: store.manageValues)
        .animation(.snappy(duration: 0.28), value: editing)
    }

    @ViewBuilder
    private func row(for ratio: Int) -> some View {
        if let item = store.customRatio(for: ratio), editing?.id == item.id {
            editFields(for: item)
        } else {
            displayRow(for: ratio)
        }
    }

    private func displayRow(for ratio: Int) -> some View {
        let custom = store.customRatio(for: ratio)
        let isFavourite = store.isFavourite(ratio)
        let canStar = store.canFavourite(ratio)

        return HStack(spacing: 8) {
            Button {
                withAnimation(.snappy(duration: 0.28)) {
                    store.toggleFavourite(ratio)
                }
            } label: {
                Image(systemName: isFavourite ? "star.fill" : "star")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isFavourite ? Theme.labelAccent(for: scheme) : Color.primary.opacity(0.45))
                    .frame(width: 36, height: 36)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .disabled(!canStar)
            .opacity(canStar ? 1 : 0.3)
            .accessibilityLabel(isFavourite ? "Favorit entfernen" : "Als Favorit anpinnen")
            .accessibilityValue("1 zu \(ratio)")

            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("1:\(ratio)")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .monospacedDigit()
                    Text(MixFormat.percent(forRatio: ratio))
                        .font(.system(.footnote, design: .rounded).weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Text(subtitle(for: custom))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            if let custom {
                rowButton(symbol: "pencil", label: "1:\(ratio) bearbeiten") {
                    beginEdit(custom)
                }
                rowButton(symbol: "trash", label: "1:\(ratio) löschen", destructive: true) {
                    deleting = custom
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
    }

    private func subtitle(for custom: CustomRatio?) -> String {
        guard let custom else { return "Vorgabe" }
        return custom.label.isEmpty ? "Eigene Mischung" : custom.label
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

    // MARK: - Editing

    private func editFields(for item: CustomRatio) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                ratioInput($editRatio, placeholder: "37", focus: .editRatio)
                    .frame(width: 98)
                nameInput($editLabel, placeholder: "Name (optional)", focus: .editLabel)
            }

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
        .onChange(of: editRatio) { _, _ in editIssue = nil }
    }

    // MARK: - Fields

    private func ratioInput(_ text: Binding<String>, placeholder: String, focus: Field) -> some View {
        HStack(spacing: 4) {
            Text("1 :")
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)

            TextField(placeholder, text: text)
                .font(.system(.headline, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .keyboardType(.numberPad)
                .focused($field, equals: focus)
                .onChange(of: text.wrappedValue) { _, value in
                    let digits = String(value.filter(\.isNumber).prefix(3))
                    if digits != value {
                        text.wrappedValue = digits
                    }
                }
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    private func nameInput(_ text: Binding<String>, placeholder: String, focus: Field) -> some View {
        TextField(placeholder, text: text)
            .font(.system(.subheadline, design: .rounded).weight(.medium))
            .focused($field, equals: focus)
            .submitLabel(.done)
            .onSubmit { field = nil }
            .onChange(of: text.wrappedValue) { _, value in
                if value.count > RatioStore.labelLength {
                    text.wrappedValue = String(value.prefix(RatioStore.labelLength))
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .glassEffect(.regular.interactive(), in: .capsule)
    }

    // MARK: - Actions

    private func add() {
        guard let value = Int(newRatio) else { return }
        let issue = store.add(value: value, label: newLabel)
        addIssue = issue
        guard issue == nil else { return }

        withAnimation(.snappy(duration: 0.28)) {
            newRatio = ""
            newLabel = ""
        }
        field = nil
    }

    private func beginEdit(_ item: CustomRatio) {
        withAnimation(.snappy(duration: 0.28)) {
            editing = item
            editRatio = "\(item.value)"
            editLabel = item.label
            editIssue = nil
        }
        field = .editRatio
    }

    private func endEdit() {
        withAnimation(.snappy(duration: 0.28)) {
            editing = nil
            editIssue = nil
        }
        field = nil
    }

    private func commitEdit(_ item: CustomRatio) {
        guard let value = Int(editRatio) else {
            editIssue = .outOfRange
            return
        }
        let issue = store.update(item.id, value: value, label: editLabel)
        guard issue == nil else {
            editIssue = issue
            return
        }
        if value != item.value, item.value == selection {
            onSelect(value)
        }
        endEdit()
    }

    private func remove(_ item: CustomRatio) {
        withAnimation(.snappy(duration: 0.28)) {
            store.delete(item.id)
            if editing?.id == item.id {
                editing = nil
            }
        }
        deleting = nil
        if item.value == selection {
            onSelect(RatioStore.fallback)
        }
    }
}

#Preview {
    ManageRatiosSheet(store: RatioStore(), selection: 50, onSelect: { _ in })
}
