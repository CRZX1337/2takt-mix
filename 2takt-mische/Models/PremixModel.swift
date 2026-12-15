//
//  PremixModel.swift
//  2takt-mische
//

import Foundation
import Observation

/// The state of one premix calculation. Every change is written to the
/// defaults, so the last ratio, amount, unit and direction survive a relaunch.
@Observable
final class PremixModel {
    private(set) var ratio: Int = 50
    private(set) var direction: MixDirection = .fuelToOil
    private(set) var unitSystem: UnitSystem = .metric
    /// Metric only: type the fuel in millilitres instead of litres.
    private(set) var usesMillilitres = false
    /// The amount in whichever unit the user is currently typing in.
    private(set) var amount: Double = 5

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let storedRatio = defaults.object(forKey: Key.ratio) as? Int ?? 50
        ratio = storedRatio > 0 ? storedRatio : 50
        direction = MixDirection(rawValue: defaults.string(forKey: Key.direction) ?? "") ?? .fuelToOil
        unitSystem = UnitSystem(rawValue: defaults.string(forKey: Key.unitSystem) ?? "") ?? .metric
        usesMillilitres = defaults.object(forKey: Key.millilitres) as? Bool ?? false

        let storedAmount = defaults.object(forKey: Key.amount) as? Double ?? 5
        amount = storedAmount >= 0 ? storedAmount : 5
    }

    // MARK: - Units

    /// The unit of the field the user types in.
    var inputUnit: VolumeUnit {
        switch (direction, unitSystem) {
        case (.fuelToOil, .metric): return usesMillilitres ? .millilitre : .litre
        case (.fuelToOil, .imperial): return .gallon
        case (.oilToFuel, .metric): return .millilitre
        case (.oilToFuel, .imperial): return .fluidOunce
        }
    }

    /// The unit the result is shown in.
    var resultUnit: VolumeUnit {
        switch (direction, unitSystem) {
        case (.fuelToOil, .metric): return .millilitre
        case (.fuelToOil, .imperial): return .fluidOunce
        case (.oilToFuel, .metric): return fuelLitres >= 1 ? .litre : .millilitre
        case (.oilToFuel, .imperial): return .gallon
        }
    }

    // MARK: - Calculation

    /// The fuel this mix holds, in litres.
    var fuelLitres: Double {
        let entered = amount * inputUnit.litres
        return direction == .fuelToOil ? entered : entered * Double(ratio)
    }

    /// The oil this mix needs, in millilitres.
    var oilMillilitres: Double {
        fuelLitres * 1000 / Double(ratio)
    }

    /// The result, in its own unit.
    var resultValue: Double {
        switch direction {
        case .fuelToOil: return oilMillilitres / (resultUnit.litres * 1000)
        case .oilToFuel: return fuelLitres / resultUnit.litres
        }
    }

    var resultText: String {
        MixFormat.string(resultValue, unit: resultUnit)
    }

    var amountText: String {
        MixFormat.string(amount, unit: inputUnit)
    }

    // MARK: - Changes

    func setRatio(_ newValue: Int) {
        guard newValue != ratio, newValue > 0 else { return }
        ratio = newValue
        save()
    }

    func setAmount(_ newValue: Double) {
        guard newValue.isFinite, newValue >= 0, newValue != amount else { return }
        amount = newValue
        save()
    }

    /// Swap the calculation round, carrying the result over as the new input.
    func flip() {
        let carried = resultValue * resultUnit.litres
        direction = direction == .fuelToOil ? .oilToFuel : .fuelToOil
        amount = carried / inputUnit.litres
        save()
    }

    /// Take the fuel a container still holds into the calculator, as the fuel side.
    func fillFuel(litres: Double) {
        guard litres.isFinite, litres >= 0 else { return }
        direction = .fuelToOil
        amount = litres / inputUnit.litres
        save()
    }

    func setUnitSystem(_ newValue: UnitSystem) {
        guard newValue != unitSystem else { return }
        let inLitres = amount * inputUnit.litres
        unitSystem = newValue
        amount = inLitres / inputUnit.litres
        save()
    }

    func setUsesMillilitres(_ flag: Bool) {
        guard flag != usesMillilitres else { return }
        let inLitres = amount * inputUnit.litres
        usesMillilitres = flag
        amount = inLitres / inputUnit.litres
        save()
    }

    /// One tap of the stepper; `delta` is -1 or 1.
    func step(by delta: Double) {
        amount = max(0, amount + delta * inputUnit.step)
        save()
    }

    private func save() {
        defaults.set(ratio, forKey: Key.ratio)
        defaults.set(direction.rawValue, forKey: Key.direction)
        defaults.set(unitSystem.rawValue, forKey: Key.unitSystem)
        defaults.set(usesMillilitres, forKey: Key.millilitres)
        defaults.set(amount, forKey: Key.amount)
    }

    private enum Key {
        static let ratio = "premix.ratio"
        static let direction = "premix.direction"
        static let unitSystem = "premix.unitSystem"
        static let millilitres = "premix.millilitres"
        static let amount = "premix.amount"
    }
}
