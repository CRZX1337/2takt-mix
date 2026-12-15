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
