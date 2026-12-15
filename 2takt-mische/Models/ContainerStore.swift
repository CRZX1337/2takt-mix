//
//  ContainerStore.swift
//  2takt-mische
//

import Foundation
import Observation

/// A canister, mixing jug or tank the user fills from.
struct Container: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    /// The full capacity in litres.
    var capacity: Double
    /// How full it is, from 0 to 1.
    var level: Double

    /// What is still in it, in litres.
    var remaining: Double {
        capacity * level
    }
}

/// The saved containers, seeded with a few sensible ones on first launch.
@Observable
final class ContainerStore {
    static let nameLength = 24
    static let capacityRange = 0.1...1000.0

    /// The containers a fresh install starts with.
    static let defaults: [Container] = [
        Container(id: UUID(), name: "5-L-Kanister", capacity: 5, level: 1),
        Container(id: UUID(), name: "20-L-Kanister", capacity: 20, level: 1),
        Container(id: UUID(), name: "10-L-Mischkanne", capacity: 10, level: 1),
        Container(id: UUID(), name: "Piaggio Sfera", capacity: 5.2, level: 1)
    ]

    /// What is wrong with a container that could not be saved.
    enum Issue: Equatable {
        case missingName
        case capacityOutOfRange

        var message: String {
            switch self {
            case .missingName:
                return "Gib dem Behälter einen Namen."
            case .capacityOutOfRange:
                return "Die Kapazität muss zwischen 0,1 und 1000 Litern liegen."
            }
        }
    }

    private(set) var containers: [Container]

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if let data = defaults.data(forKey: Key.containers),
           let saved = try? JSONDecoder().decode([Container].self, from: data) {
            containers = saved
                .filter { $0.name.isEmpty == false && Self.capacityRange.contains($0.capacity) }
                .map { container in
                    var fixed = container
                    fixed.level = min(max(fixed.level, 0), 1)
                    return fixed
                }
        } else {
            containers = Self.defaults
        }
    }

    func container(id: UUID) -> Container? {
        containers.first { $0.id == id }
    }

    // MARK: - Changes

    /// Save a new container; returns what is wrong with it, or nil once it is saved.
    @discardableResult
    func add(name: String, capacity: Double) -> Issue? {
        let cleanName = Self.clean(name)
        guard !cleanName.isEmpty else { return .missingName }
        guard capacity.isFinite, Self.capacityRange.contains(capacity) else { return .capacityOutOfRange }

        containers.append(Container(id: UUID(), name: cleanName, capacity: capacity, level: 1))
        save()
        return nil
    }

    /// Rename one of the containers; returns what is wrong with it, or nil once
    /// it is saved.
    @discardableResult
    func rename(_ id: UUID, to name: String) -> Issue? {
        guard let index = containers.firstIndex(where: { $0.id == id }) else { return nil }
        let cleanName = Self.clean(name)
        guard !cleanName.isEmpty else { return .missingName }

        containers[index].name = cleanName
        save()
        return nil
    }

    /// Move the fill level, from 0 to 1.
    func setLevel(_ level: Double, for id: UUID) {
        guard level.isFinite, let index = containers.firstIndex(where: { $0.id == id }) else { return }
        let clamped = min(max(level, 0), 1)
        guard clamped != containers[index].level else { return }

        containers[index].level = clamped
        save()
    }

    func delete(_ id: UUID) {
        let count = containers.count
        containers.removeAll { $0.id == id }
        guard containers.count != count else { return }
        save()
    }

    private static func clean(_ name: String) -> String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(nameLength))
    }

    private func save() {
        if let data = try? JSONEncoder().encode(containers) {
            defaults.set(data, forKey: Key.containers)
        }
    }

    private enum Key {
        static let containers = "containers.list"
    }
}
