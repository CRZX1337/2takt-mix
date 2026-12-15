//
//  Mixing.swift
//  2takt-mische
//

import Foundation

/// Which side of the mixture the user types in.
enum MixDirection: String {
    case fuelToOil
    case oilToFuel
}

enum UnitSystem: String {
    case metric
    case imperial
}

/// The volumes the app works with. Imperial units are US customary.
enum VolumeUnit: String {
    case litre
    case millilitre
    case gallon
    case fluidOunce

    /// Litres in one of this unit.
    var litres: Double {
        switch self {
        case .litre: return 1
        case .millilitre: return 0.001
        case .gallon: return 3.785_411_784
        case .fluidOunce: return 0.029_573_529_562_5
        }
    }

    var symbol: String {
        switch self {
        case .litre: return "L"
        case .millilitre: return "ml"
        case .gallon: return "gal"
        case .fluidOunce: return "fl oz"
        }
    }

    /// How many decimals a value in this unit is worth showing.
    var fractionDigits: Int {
        switch self {
        case .litre, .gallon: return 3
        case .millilitre: return 1
        case .fluidOunce: return 2
        }
    }

    /// One tap of the stepper.
    var step: Double {
        switch self {
        case .litre: return 0.25
        case .millilitre: return 25
        case .gallon: return 0.1
        case .fluidOunce: return 1
        }
    }
}

/// German number formatting for the amounts, and tolerant parsing of what is typed.
enum MixFormat {
    static func string(_ value: Double, unit: VolumeUnit) -> String {
        value.formatted(
            .number
                .locale(Locale(identifier: "de_DE"))
                .grouping(.never)
                .precision(.fractionLength(0...unit.fractionDigits))
        )
    }

    /// The oil share of a mixture as a percentage, e.g. 1:50 → "2 %".
    static func percent(forRatio ratio: Int) -> String {
        let share = 100 / Double(ratio + 1)
        return share.formatted(
            .number
                .locale(Locale(identifier: "de_DE"))
                .grouping(.never)
                .precision(.fractionLength(0...1))
        ) + " %"
    }

    /// Reads "2,5" as well as "2.5", and ignores a trailing comma.
    static func parse(_ text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        var normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        if normalized.hasSuffix(".") {
            normalized.removeLast()
        }
        guard let value = Double(normalized), value.isFinite, value >= 0 else { return nil }
        return value
    }
}
