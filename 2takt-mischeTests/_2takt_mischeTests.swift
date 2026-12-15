//
//  _2takt_mischeTests.swift
//  2takt-mischeTests
//

import Foundation
import Testing
@testable import _takt_mische

struct PremixCalculationTests {
    private func model() -> PremixModel {
        let defaults = UserDefaults(suiteName: "premix.tests.\(UUID().uuidString)")!
        return PremixModel(defaults: defaults)
    }

    @Test func fiveLitresAtOneToFiftyNeedsOneHundredMillilitres() {
        let model = model()
        model.setRatio(50)
        model.setAmount(5)

        #expect(abs(model.oilMillilitres - 100) < 0.0001)
        #expect(model.resultUnit == .millilitre)
        #expect(model.resultText == "100")
    }

    @Test func ratioOfThirtyThreeIsOilierThanFifty() {
        let model = model()
        model.setAmount(5)

        model.setRatio(33)
        let oil33 = model.oilMillilitres
        model.setRatio(50)
        let oil50 = model.oilMillilitres

        #expect(oil33 > oil50)
        #expect(abs(oil33 - 151.5151515) < 0.001)
    }

    @Test func millilitresAreJustLitresScaled() {
        let model = model()
        model.setRatio(50)
        model.setAmount(2)
        model.setUsesMillilitres(true)

        #expect(model.inputUnit == .millilitre)
        #expect(abs(model.amount - 2000) < 0.0001)
        #expect(abs(model.oilMillilitres - 40) < 0.0001)
        #expect(abs(model.fuelLitres - 2) < 0.0001)
    }

    @Test func flippingCarriesTheResultOver() {
        let model = model()
        model.setRatio(40)
        model.setAmount(4)
        let oil = model.oilMillilitres

        model.flip()

        #expect(model.direction == .oilToFuel)
        #expect(abs(model.amount - oil) < 0.0001)
        #expect(abs(model.fuelLitres - 4) < 0.0001)
        #expect(model.resultUnit == .litre)
        #expect(abs(model.resultValue - 4) < 0.0001)
    }

    @Test func imperialUsesUSGallonsAndFluidOunces() {
        let model = model()
        model.setRatio(50)
        model.setAmount(1)
        model.setUnitSystem(.imperial)

        #expect(model.inputUnit == .gallon)
        #expect(abs(model.fuelLitres - 3.785411784) < 0.0001)
        #expect(model.resultUnit == .fluidOunce)
        #expect(abs(model.resultValue - 2.56) < 0.01)
    }

    @Test func theLastChoiceSurvivesARelaunch() {
        let defaults = UserDefaults(suiteName: "premix.tests.\(UUID().uuidString)")!
        let first = PremixModel(defaults: defaults)
        first.setRatio(66)
        first.setAmount(12.5)
        first.setUnitSystem(.imperial)
        first.flip()

        let second = PremixModel(defaults: defaults)

        #expect(second.ratio == 66)
        #expect(abs(second.amount - first.amount) < 0.0001)
        #expect(second.unitSystem == .imperial)
        #expect(second.direction == .oilToFuel)
    }

    @Test func parsingAcceptsAComma() {
        #expect(MixFormat.parse("2,5") == 2.5)
        #expect(MixFormat.parse("0,") == 0)
        #expect(MixFormat.parse("12") == 12)
        #expect(MixFormat.parse("") == nil)
        #expect(MixFormat.parse("abc") == nil)
    }
}

struct RatioStoreTests {
    private func store() -> RatioStore {
        let defaults = UserDefaults(suiteName: "ratios.tests.\(UUID().uuidString)")!
        return RatioStore(defaults: defaults)
    }

    @Test func customRatioIsSavedAndRejectedWhenDuplicate() {
        let store = store()
        #expect(store.add(value: 37, label: "Rasenmäher") == nil)
        #expect(store.label(for: 37) == "Rasenmäher")
        #expect(store.pickerValues.contains(37))
        #expect(store.add(value: 37, label: "") == .duplicate)
        #expect(store.add(value: 50, label: "") == .duplicate)
        #expect(store.add(value: 1, label: "") == .outOfRange)
    }

    @Test func favouritesPinAtTheFrontUpToFour() {
        let store = store()
        store.toggleFavourite(50)
        store.toggleFavourite(25)
        #expect(store.pickerValues.prefix(2) == [50, 25])

        store.toggleFavourite(33)
        store.toggleFavourite(40)
        #expect(store.favourites.count == 4)
        #expect(!store.canFavourite(66))
        store.toggleFavourite(66)
        #expect(store.favourites.count == 4)

        store.toggleFavourite(25)
        #expect(store.canFavourite(66))
    }

    @Test func editingAndDeletingKeepsTheStarsInStep() {
        let store = store()
        #expect(store.add(value: 37, label: "") == nil)
        let item = store.customRatio(for: 37)!
        store.toggleFavourite(37)
        #expect(store.update(item.id, value: 38, label: "Kettensäge") == nil)
        #expect(store.favourites == [38])
        #expect(store.label(for: 38) == "Kettensäge")

        store.delete(item.id)
        #expect(store.customRatio(for: 38) == nil)
        #expect(store.favourites.isEmpty)
    }

    @Test func percentShowsTheOilShare() {
        #expect(MixFormat.percent(forRatio: 50) == "2 %")
        #expect(MixFormat.percent(forRatio: 33) == "2,9 %")
    }
}

struct ContainerStoreTests {
    private func store() -> ContainerStore {
        let defaults = UserDefaults(suiteName: "containers.tests.\(UUID().uuidString)")!
        return ContainerStore(defaults: defaults)
    }

    @Test func shipsWithTheDefaults() {
        let store = store()
        #expect(store.containers.map(\.name) == ["5-L-Kanister", "20-L-Kanister", "10-L-Mischkanne", "Piaggio Sfera"])
        #expect(store.containers.map(\.capacity) == [5, 20, 10, 5.2])
        #expect(store.containers.allSatisfy { $0.level == 1 })
    }

    @Test func remainingIsCapacityTimesLevel() {
        let store = store()
        let item = store.containers[1]
        store.setLevel(0.25, for: item.id)
        #expect(store.container(id: item.id)?.remaining == 5)

        store.setLevel(2, for: item.id)
        #expect(store.container(id: item.id)?.level == 1)
        store.setLevel(-1, for: item.id)
        #expect(store.container(id: item.id)?.level == 0)
    }

    @Test func addsRenamesAndDeletes() {
        let store = store()
        #expect(store.add(name: "  Werkstatt-Tank ", capacity: 6.5) == nil)
        let added = store.containers.last
        #expect(added?.name == "Werkstatt-Tank")
        #expect(added?.capacity == 6.5)
        #expect(added?.level == 1)

        #expect(store.add(name: "  ", capacity: 5) == .missingName)
        #expect(store.add(name: "Zu groß", capacity: 0) == .capacityOutOfRange)
        #expect(store.add(name: "Zu groß", capacity: 2000) == .capacityOutOfRange)

        let id = added!.id
        #expect(store.rename(id, to: "Kettensägen-Tank") == nil)
        #expect(store.container(id: id)?.name == "Kettensägen-Tank")
        #expect(store.rename(id, to: "") == .missingName)

        store.delete(id)
        #expect(store.container(id: id) == nil)
        #expect(store.containers.count == 4)
    }

    @Test func levelAndChangesSurviveARelaunch() {
        let defaults = UserDefaults(suiteName: "containers.tests.\(UUID().uuidString)")!
        let first = ContainerStore(defaults: defaults)
        let sfera = first.containers.first { $0.name == "Piaggio Sfera" }!
        first.setLevel(0.5, for: sfera.id)

        let second = ContainerStore(defaults: defaults)
        #expect(second.containers.count == 4)
        #expect(second.container(id: sfera.id)?.level == 0.5)
        #expect(second.container(id: sfera.id)?.remaining == 2.6)
    }
}

struct FillFuelTests {
    private func model() -> PremixModel {
        let defaults = UserDefaults(suiteName: "fill.tests.\(UUID().uuidString)")!
        return PremixModel(defaults: defaults)
    }

    @Test func fillsFuelInLitresAndComputesOil() {
        let model = model()
        model.fillFuel(litres: 3.75)
        #expect(model.direction == .fuelToOil)
        #expect(abs(model.amount - 3.75) < 0.0001)
        #expect(abs(model.oilMillilitres - 75) < 0.0001)
    }

    @Test func fillsFuelInMillilitresAndGallons() {
        let model = model()
        model.setUsesMillilitres(true)
        model.fillFuel(litres: 2)
        #expect(abs(model.amount - 2000) < 0.0001)

        model.setUnitSystem(.imperial)
        model.fillFuel(litres: 3.785_411_784)
        #expect(abs(model.amount - 1) < 0.0001)
    }

    @Test func fillsFuelWhenTheCalculatorWasReversed() {
        let model = model()
        model.setRatio(40)
        model.flip()
        #expect(model.direction == .oilToFuel)

        model.fillFuel(litres: 5)
        #expect(model.direction == .fuelToOil)
        #expect(abs(model.amount - 5) < 0.0001)
        #expect(abs(model.oilMillilitres - 125) < 0.0001)
    }
}

struct MixHistoryStoreTests {
    private func store() -> MixHistoryStore {
        let defaults = UserDefaults(suiteName: "history.tests.\(UUID().uuidString)")!
        return MixHistoryStore(defaults: defaults)
    }

    @Test func confirmedMixesAreListedNewestFirst() {
        let store = store()
        let early = Date(timeIntervalSince1970: 1_000)
        let late = Date(timeIntervalSince1970: 2_000)

        #expect(store.confirm(ratio: 50, fuelLitres: 5, oilMillilitres: 100, at: early) != nil)
        #expect(store.confirm(ratio: 40, fuelLitres: 10, oilMillilitres: 250, at: late) != nil)

        #expect(store.records.map(\.ratio) == [40, 50])
        #expect(store.records.first?.fuelLitres == 10)
        #expect(store.records.first?.oilMillilitres == 250)
        #expect(store.records.last?.date == early)
    }

    @Test func emptyOrNegativeMixesAreNotSaved() {
        let store = store()
        #expect(store.confirm(ratio: 50, fuelLitres: 0, oilMillilitres: 0) == nil)
        #expect(store.confirm(ratio: 50, fuelLitres: -5, oilMillilitres: 100) == nil)
        #expect(store.confirm(ratio: 0, fuelLitres: 5, oilMillilitres: 100) == nil)
        #expect(store.records.isEmpty)
    }

    @Test func deleteCanBeRestoredInOrder() {
        let store = store()
        let a = store.confirm(ratio: 25, fuelLitres: 1, oilMillilitres: 40, at: Date(timeIntervalSince1970: 1_000))!
        _ = store.confirm(ratio: 50, fuelLitres: 5, oilMillilitres: 100, at: Date(timeIntervalSince1970: 2_000))!
        _ = store.confirm(ratio: 66, fuelLitres: 2, oilMillilitres: 30.3, at: Date(timeIntervalSince1970: 3_000))!

        store.delete(a.id)
        #expect(store.records.count == 2)
        #expect(store.records.map(\.ratio) == [66, 50])

        store.restore(a)
        #expect(store.records.map(\.ratio) == [66, 50, 25])

        store.restore(a)
        #expect(store.records.count == 3)
    }

    @Test func historySurvivesRelaunchAndCanBeCleared() {
        let defaults = UserDefaults(suiteName: "history.tests.\(UUID().uuidString)")!
        let first = MixHistoryStore(defaults: defaults)
        first.confirm(ratio: 33, fuelLitres: 3.3, oilMillilitres: 100)

        let second = MixHistoryStore(defaults: defaults)
        #expect(second.records.count == 1)
        #expect(second.records.first?.ratio == 33)

        second.clearAll()
        let third = MixHistoryStore(defaults: defaults)
        #expect(third.records.isEmpty)
    }
}
