//
//  MixHistoryStore.swift
//  2takt-mische
//

import Foundation
import Observation

/// One mix the user confirmed in the calculator.
struct MixRecord: Codable, Identifiable, Equatable {
    var id: UUID
    var date: Date
    var ratio: Int
    /// The fuel in the mix, in litres.
    var fuelLitres: Double
    /// The oil in the mix, in millilitres.
    var oilMillilitres: Double
}

/// The confirmed mixes, newest first.
@Observable
final class MixHistoryStore {
    private(set) var records: [MixRecord]

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if let data = defaults.data(forKey: Key.records),
           let saved = try? JSONDecoder().decode([MixRecord].self, from: data) {
            records = saved
                .filter { $0.ratio > 0 && $0.fuelLitres > 0 && $0.oilMillilitres > 0 }
                .sorted { $0.date > $1.date }
        } else {
            records = []
        }
    }

    /// Write a confirmed mix to the top of the list.
    @discardableResult
    func confirm(
        ratio: Int,
        fuelLitres: Double,
        oilMillilitres: Double,
        at date: Date = .now
    ) -> MixRecord? {
        guard ratio > 0,
              fuelLitres.isFinite, fuelLitres > 0,
              oilMillilitres.isFinite, oilMillilitres > 0 else { return nil }

        let record = MixRecord(
            id: UUID(),
            date: date,
            ratio: ratio,
            fuelLitres: fuelLitres,
            oilMillilitres: oilMillilitres
        )
        records.append(record)
        records.sort { $0.date > $1.date }
        save()
        return record
    }

    func delete(_ id: UUID) {
        let count = records.count
        records.removeAll { $0.id == id }
        guard records.count != count else { return }
        save()
    }

    /// Put a deleted mix back where it belongs.
    func restore(_ record: MixRecord) {
        guard !records.contains(where: { $0.id == record.id }) else { return }
        records.append(record)
        records.sort { $0.date > $1.date }
        save()
    }

    func clearAll() {
        guard !records.isEmpty else { return }
        records.removeAll()
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(records) {
            defaults.set(data, forKey: Key.records)
        }
    }

    private enum Key {
        static let records = "history.records"
    }
}
