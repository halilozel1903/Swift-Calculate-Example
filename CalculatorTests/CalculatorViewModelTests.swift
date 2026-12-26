//
//  CalculatorViewModelTests.swift
//  CalculatorTests
//

import Foundation
import Testing

@testable import Calculator

@MainActor
@Suite("Calculator view model")
struct CalculatorViewModelTests {
    private func makeViewModel(
        suiteName: String = UUID().uuidString,
        resetSuite: Bool = true
    ) throws -> CalculatorViewModel {
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        if resetSuite {
            defaults.removePersistentDomain(forName: suiteName)
        }
        return CalculatorViewModel(
            engine: CalculatorEngine(locale: Locale(identifier: "en_US")),
            historyStore: CalculationHistoryStore(defaults: defaults, key: "tests.history")
        )
    }

    @Test("Publishes a formatted result")
    func successfulCalculation() throws {
        let viewModel = try makeViewModel()
        viewModel.firstOperandText = "12"
        viewModel.secondOperandText = "4"

        viewModel.calculate(.division)

        #expect(viewModel.resultText == "3")
        #expect(viewModel.lastOperation == .division)
        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.history.count == 1)
    }

    @Test("Publishes an error message and clears the stale result")
    func failedCalculation() throws {
        let viewModel = try makeViewModel()
        viewModel.firstOperandText = "12"
        viewModel.secondOperandText = "4"
        viewModel.calculate(.addition)

        viewModel.secondOperandText = "0"
        viewModel.calculate(.division)

        #expect(viewModel.resultText == nil)
        #expect(viewModel.lastOperation == nil)
        #expect(viewModel.errorMessage == CalculatorError.divisionByZero.localizedDescription)
    }

    @Test("Clear resets operands and result")
    func clear() throws {
        let viewModel = try makeViewModel()
        viewModel.firstOperandText = "1"
        viewModel.secondOperandText = "2"
        viewModel.calculate(.addition)

        viewModel.clear()

        #expect(viewModel.firstOperandText.isEmpty)
        #expect(viewModel.secondOperandText.isEmpty)
        #expect(viewModel.resultText == nil)
        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.displayText == "0")
        #expect(viewModel.isEmpty)
    }

    @Test("The history shows calculations the way they are written", arguments: [
        (CalculatorOperation.percent, "19%"), (.squareRoot, "\u{221A}(19)"), (.square, "(19)\u{00B2}"),
        (.reciprocal, "1/(19)"), (.tenPow, "10^(19)"), (.sine, "sin(19)")
    ])
    func historyExpressions(operation: CalculatorOperation, text: String) {
        #expect(operation.expression(for: "19") == text)
    }

    @Test("Keypad evaluates a basic expression")
    func keypadAddition() throws {
        let viewModel = try makeViewModel()
        viewModel.input(.digit(1))
        viewModel.input(.digit(2))
        viewModel.input(.operation(.addition))
        viewModel.input(.digit(3))
        viewModel.input(.equals)

        #expect(viewModel.displayText == "15")
        #expect(viewModel.history.first?.expression == "12 + 3")
        #expect(viewModel.history.first?.result == "15")
    }

    @Test("Keypad chains binary operations")
    func keypadChaining() throws {
        let viewModel = try makeViewModel()
        viewModel.input(.digit(1))
        viewModel.input(.operation(.addition))
        viewModel.input(.digit(2))
        viewModel.input(.operation(.addition))
        viewModel.input(.digit(3))
        viewModel.input(.equals)

        #expect(viewModel.displayText == "6")
    }

    @Test("Percent and sign change update the display")
    func percentAndNegate() throws {
        let viewModel = try makeViewModel()
        viewModel.input(.digit(5))
        viewModel.input(.digit(0))
        viewModel.input(.operation(.percent))
        #expect(viewModel.displayText == "0.5")

        viewModel.input(.operation(.negate))
        #expect(viewModel.displayText == "-0.5")
    }

    @Test("Scientific square root works from the keypad")
    func keypadSquareRoot() throws {
        let viewModel = try makeViewModel()
        viewModel.input(.digit(9))
        viewModel.input(.operation(.squareRoot))
        #expect(viewModel.displayText == "3")
        #expect(viewModel.history.first?.result == "3")
    }

    @Test("All clear resets keypad state")
    func allClear() throws {
        let viewModel = try makeViewModel()
        viewModel.input(.digit(8))
        viewModel.input(.operation(.multiplication))
        viewModel.input(.allClear)

        #expect(viewModel.displayText == "0")
        #expect(viewModel.expressionText.isEmpty)
        #expect(viewModel.errorMessage == nil)
    }

    @Test("History persists and can be restored")
    func historyPersistence() throws {
        let suite = UUID().uuidString
        let first = try makeViewModel(suiteName: suite)
        first.input(.digit(2))
        first.input(.operation(.multiplication))
        first.input(.digit(5))
        first.input(.equals)

        let second = try makeViewModel(suiteName: suite, resetSuite: false)
        #expect(second.history.count == 1)
        #expect(second.history.first?.result == "10")

        if let entry = second.history.first {
            second.restore(entry)
            #expect(second.displayText == "10")
        }
    }

    @Test("Clear history empties the store")
    func clearHistory() throws {
        let viewModel = try makeViewModel()
        viewModel.input(.digit(1))
        viewModel.input(.operation(.addition))
        viewModel.input(.digit(1))
        viewModel.input(.equals)
        viewModel.clearHistory()
        #expect(viewModel.history.isEmpty)
    }

    /// Presses the keys of a text such as `2+3=C`.
    private func press(_ keys: String, on viewModel: CalculatorViewModel) throws {
        let named: [Character: CalculatorKey] = [
            "+": .operation(.addition), "-": .operation(.subtraction),
            "*": .operation(.multiplication), "/": .operation(.division),
            "r": .operation(.squareRoot), "p": .constantPi,
            "=": .equals, ".": .decimal, "C": .clear
        ]
        for key in keys {
            viewModel.input(try #require(key.wholeNumberValue.map(CalculatorKey.digit) ?? named[key]))
        }
    }

    @Test("Every operation uses the number on the display", arguments: [
        // A result with a thousands separator is still the same number.
        ("999+235=r*1=", "35.12833614"),
        // C after a result starts again.
        ("3+5=C+2=", "2"),
        // √ and constants count as typed numbers.
        ("5+9r+1=", "9"),
        ("2+3=9r+1=", "4"),
        ("2+3=p-p=", "0"),
        // C while an operation waits only removes the second number.
        ("5+3C4=", "9"),
        // A result continues with its exact value.
        ("1/3=*3=", "1"),
        ("2r*2r=", "2"),
        // Another operation replaces the one before.
        ("8+-3=", "5")
    ])
    func sequences(keys: String, expected: String) throws {
        let viewModel = try makeViewModel()
        try press(keys, on: viewModel)
        #expect(viewModel.displayText == expected)
    }

    @Test("A restored result keeps its exact value")
    func restoreExactValue() throws {
        let viewModel = try makeViewModel()
        try press("5000/3=", on: viewModel)
        let entry = try #require(viewModel.history.first)
        try press("C", on: viewModel)
        viewModel.restore(entry)
        try press("*3=", on: viewModel)
        #expect(viewModel.displayText == "5,000")
    }

    @Test("An error starts again from zero")
    func errorInAChain() throws {
        let viewModel = try makeViewModel()
        try press("8/0+", on: viewModel)
        #expect(viewModel.errorMessage == CalculatorError.divisionByZero.localizedDescription)
        try press("4=", on: viewModel)
        #expect(viewModel.displayText == "4")
        #expect(viewModel.errorMessage == nil)
    }
}
