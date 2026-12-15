//
//  RatioStore.swift
//  2takt-mische
//

import Foundation
import Observation

/// A ratio the user saved themselves, such as 1:37 for a lawn mower.
struct CustomRatio: Codable, Identifiable, Equatable {
    var id: UUID
    var value: Int
    var label: String
}

/// The ratios the picker offers: the presets and the user's own, plus up to
/// four starred ones that sit at the front of the row.
@Observable
final class RatioStore {
    static let presets = [25, 33, 40, 50, 66, 100]
    static let maxFavourites = 4
    static let range = 2...500
    static let labelLength = 24
    /// The ratio the picker falls back to when the chosen one is deleted.
    static let fallback = 50

    /// What is wrong with a ratio that could not be saved.
    enum Issue: Equatable {
        case outOfRange
        case duplicate

        var message: String {
            switch self {
            case .outOfRange:
                return "Das Verhältnis muss zwischen 1:\(RatioStore.range.lowerBound) und 1:\(RatioStore.range.upperBound) liegen."
            case .duplicate:
                return "Diese Mischung gibt es schon."
            }
        }
    }

    private(set) var custom: [CustomRatio]
    /// The starred ratios, in the order they were starred.
    private(set) var favourites: [Int]

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let saved = defaults.data(forKey: Key.custom)
            .flatMap { try? JSONDecoder().decode([CustomRatio].self, from: $0) } ?? []
        let usable = saved.filter { Self.range.contains($0.value) && !Self.presets.contains($0.value) }
        custom = usable

        let stored = defaults.array(forKey: Key.favourites) as? [Int] ?? []
        var pinned: [Int] = []
        for ratio in stored
        where (Self.presets.contains(ratio) || usable.contains { $0.value == ratio })
            && !pinned.contains(ratio)
            && pinned.count < Self.maxFavourites {
            pinned.append(ratio)
        }
        favourites = pinned
    }

    // MARK: - The picker

    /// The ratios in the order of the chip row: the favourites first, then
    /// the presets and the user's own.
    var pickerValues: [Int] {
        favourites
            + Self.presets.filter { !favourites.contains($0) }
            + custom.map(\.value).sorted().filter { !favourites.contains($0) }
    }

    /// Every ratio for the list: the presets, then the user's own.
    var manageValues: [Int] {
        Self.presets + custom.map(\.value).sorted()
    }

    func isFavourite(_ ratio: Int) -> Bool {
        favourites.contains(ratio)
    }

    func canFavourite(_ ratio: Int) -> Bool {
        isFavourite(ratio) || favourites.count < Self.maxFavourites
    }

    func customRatio(for ratio: Int) -> CustomRatio? {
        custom.first { $0.value == ratio }
    }

    /// The user's own name for a ratio, when it has one.
    func label(for ratio: Int) -> String? {
        guard let label = customRatio(for: ratio)?.label, !label.isEmpty else { return nil }
        return label
    }

    // MARK: - Changes

    /// Save a new ratio; returns what is wrong with it, or nil once it is saved.
    @discardableResult
    func add(value: Int, label: String) -> Issue? {
        guard Self.range.contains(value) else { return .outOfRange }
        guard !manageValues.contains(value) else { return .duplicate }
        custom.append(CustomRatio(id: UUID(), value: value, label: Self.clean(label)))
        save()
        return nil
    }

    /// Change one of the user's ratios; returns what is wrong with it, or nil
    /// once it is saved.
    @discardableResult
    func update(_ id: UUID, value: Int, label: String) -> Issue? {
        guard let index = custom.firstIndex(where: { $0.id == id }) else { return nil }
        guard Self.range.contains(value) else { return .outOfRange }
        let old = custom[index].value
        guard value == old || !manageValues.contains(value) else { return .duplicate }

        custom[index].value = value
        custom[index].label = Self.clean(label)
        if old != value, let star = favourites.firstIndex(of: old) {
            favourites[star] = value
        }
        save()
        return nil
    }

    func delete(_ id: UUID) {
        guard let index = custom.firstIndex(where: { $0.id == id }) else { return }
        let value = custom[index].value
        custom.remove(at: index)
        favourites.removeAll { $0 == value }
        save()
    }

    func toggleFavourite(_ ratio: Int) {
        if let index = favourites.firstIndex(of: ratio) {
            favourites.remove(at: index)
        } else {
            guard favourites.count < Self.maxFavourites, manageValues.contains(ratio) else { return }
            favourites.append(ratio)
        }
        save()
    }

    private static func clean(_ label: String) -> String {
        String(label.trimmingCharacters(in: .whitespacesAndNewlines).prefix(labelLength))
    }

    private func save() {
        if let data = try? JSONEncoder().encode(custom) {
            defaults.set(data, forKey: Key.custom)
        }
        defaults.set(favourites, forKey: Key.favourites)
    }

    private enum Key {
        static let custom = "ratios.custom"
        static let favourites = "ratios.favourites"
    }
}
