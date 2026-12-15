//
//  HistorySheet.swift
//  2takt-mische
//

import SwiftUI

/// The list of confirmed mixes, grouped by day, with swipe-to-delete and undo.
struct HistorySheet: View {
    let store: MixHistoryStore
    let ratios: RatioStore
    let onReuse: (MixRecord) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var deleted: MixRecord?
    @State private var confirmsClear = false

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                header

                if store.records.isEmpty {
                    emptyState
                } else {
                    list
                }
            }

            if let deleted {
                undoBar(for: deleted)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.28), value: deleted)
        .task(id: deleted?.id) {
            guard deleted != nil else { return }
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            withAnimation(.snappy(duration: 0.25)) {
                deleted = nil
            }
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: store.records)
        .confirmationDialog("Verlauf löschen?", isPresented: $confirmsClear) {
            Button("Alle löschen", role: .destructive) {
                withAnimation(.snappy(duration: 0.28)) {
                    store.clearAll()
                    deleted = nil
                }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Alle gespeicherten Gemische werden entfernt.")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Text("Verlauf")
                .font(.system(.title3, design: .rounded).weight(.bold))

            Spacer(minLength: 12)

            Menu {
                Button("Alle löschen", systemImage: "trash", role: .destructive) {
                    confirmsClear = true
                }
                .disabled(store.records.isEmpty)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.primary)
                    .frame(width: 36, height: 36)
                    .contentShape(.circle)
            }
            .glassEffect(.regular.interactive(), in: .circle)
            .accessibilityLabel("Verlauf-Optionen")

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

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()

            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Theme.labelAccent(for: scheme))

            Text("Noch keine Gemische")
                .font(.system(.headline, design: .rounded).weight(.bold))

            Text("Bestätige im Rechner ein Gemisch, dann erscheint es hier.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - List

    private enum Entry: Identifiable {
        case day(Date)
        case record(MixRecord)

        var id: String {
            switch self {
            case .day(let day):
                return "day-\(day.timeIntervalSinceReferenceDate)"
            case .record(let record):
                return record.id.uuidString
            }
        }
    }

    /// The records in order, with a day header in front of each day's first one.
    private var entries: [Entry] {
        let calendar = Calendar.current
        var result: [Entry] = []
        var currentDay: Date?
        for record in store.records {
            let day = calendar.startOfDay(for: record.date)
            if day != currentDay {
                result.append(.day(day))
                currentDay = day
            }
            result.append(.record(record))
        }
        return result
    }

    private var list: some View {
        List {
            ForEach(entries) { entry in
                switch entry {
                case .day(let day):
                    Text(dayTitle(day))
                        .font(.system(.footnote, design: .rounded).weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: 560, alignment: .leading)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .listRowInsets(EdgeInsets(top: 2, leading: 20, bottom: 2, trailing: 20))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)

                case .record(let record):
                    Button {
                        reuse(record)
                    } label: {
                        card(for: record)
                            .frame(maxWidth: 560)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            remove(record)
                        } label: {
                            Label("Löschen", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .listSectionSeparator(.hidden)
        .scrollBounceBehavior(.basedOnSize)
    }

    private func card(for record: MixRecord) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("1:\(record.ratio)")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .monospacedDigit()

                    Text(MixFormat.percent(forRatio: record.ratio))
                        .font(.system(.caption, design: .rounded).weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)

                    if let label = ratios.label(for: record.ratio) {
                        Text(label)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                Text(mixText(for: record))
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 8)

            Text(timeText(record.date))
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Übernimmt Mischung und Menge in den Rechner")
    }

    private func undoBar(for record: MixRecord) -> some View {
        HStack(spacing: 12) {
            Text("1:\(record.ratio) gelöscht")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .lineLimit(1)

            Spacer(minLength: 8)

            Button {
                undo(record)
            } label: {
                Text("Rückgängig")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(Theme.labelAccent(for: scheme))
                    .padding(.vertical, 4)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
        .frame(maxWidth: 560)
    }

    // MARK: - Text

    private func mixText(for record: MixRecord) -> String {
        let fuel = MixFormat.string(record.fuelLitres, unit: .litre)
        let oil = MixFormat.string(record.oilMillilitres, unit: .millilitre)
        return "\(fuel) L Benzin · \(oil) ml Öl"
    }

    private func dayTitle(_ day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Heute" }
        if calendar.isDateInYesterday(day) { return "Gestern" }
        return day.formatted(
            .dateTime
                .locale(Locale(identifier: "de_DE"))
                .weekday(.wide)
                .day()
                .month(.wide)
                .year()
        )
    }

    private func timeText(_ date: Date) -> String {
        date.formatted(
            Date.FormatStyle(date: .omitted, time: .shortened, locale: Locale(identifier: "de_DE"))
        )
    }

    // MARK: - Actions

    private func reuse(_ record: MixRecord) {
        onReuse(record)
        dismiss()
    }

    private func remove(_ record: MixRecord) {
        withAnimation(.snappy(duration: 0.28)) {
            store.delete(record.id)
            deleted = record
        }
    }

    private func undo(_ record: MixRecord) {
        withAnimation(.snappy(duration: 0.28)) {
            store.restore(record)
            deleted = nil
        }
    }
}

#Preview {
    HistorySheet(store: MixHistoryStore(), ratios: RatioStore(), onReuse: { _ in })
}
