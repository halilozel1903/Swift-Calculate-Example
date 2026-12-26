//
//  CalculatorViewModel.swift
//  Calculator
//

import Foundation
import Observation

/// Drives a classic calculator keypad: display, pending op, history and errors.
@MainActor
@Observable
final class CalculatorViewModel {
    /// Text shown on the main display.
    private(set) var displayText = "0"

    /// Optional expression preview (for example `12 ×`).
    private(set) var expressionText = ""

    /// Message describing why the last calculation failed.
    private(set) var errorMessage: String?

    /// Completed calculations, newest first.
    private(set) var history: [CalculationHistoryEntry] = []

    /// True while digits are added to the display. Otherwise the next digit replaces it.
    private var isTyping = false

    /// The exact number behind the display. The text is rounded, so it isn't read back while nothing is typed.
    private var displayValue = 0.0

    /// True when the display holds a number that no operation has used yet: typed, computed by √, or a constant.
    private var hasNewOperand = false

    /// The left side of the pending operation, or the last result.
    private var storedValue: Double?
    private var pendingOperation: CalculatorOperation?
    private let engine: CalculatorEngine
    private let historyStore: CalculationHistoryStore

    /// Optional two-operand text inputs kept for direct `calculate(_:)` call sites
    /// and tests; the keypad UI drives `displayText` instead.
    var firstOperandText = ""
    var secondOperandText = ""
    private(set) var resultText: String?
    private(set) var lastOperation: CalculatorOperation?

    init(
        engine: CalculatorEngine = CalculatorEngine(),
        historyStore: CalculationHistoryStore = CalculationHistoryStore()
    ) {
        self.engine = engine
        self.historyStore = historyStore
        history = historyStore.load()
    }

    var isEmpty: Bool {
        displayText == "0"
            && expressionText.isEmpty
            && errorMessage == nil
            && storedValue == nil
            && pendingOperation == nil
            && firstOperandText.isEmpty
            && secondOperandText.isEmpty
            && resultText == nil
    }

    var decimalSeparator: String { engine.decimalSeparator }

    var clearKeyTitle: String {
        isTyping || displayText != "0" ? "C" : "AC"
    }

    /// Evaluates `operation` using `firstOperandText` and `secondOperandText`.
    func calculate(_ operation: CalculatorOperation) {
        do {
            let value = try engine.evaluate(
                operation,
                firstOperandText: firstOperandText,
                secondOperandText: secondOperandText
            )
            resultText = engine.formatted(value)
            lastOperation = operation
            errorMessage = nil
            appendHistory(
                expression: "\(firstOperandText) \(operation.symbol) \(secondOperandText)",
                value: value
            )
        } catch {
            resultText = nil
            lastOperation = nil
            errorMessage = error.localizedDescription
        }
    }

    /// Resets operands, keypad state, result and any error.
    func clear() {
        firstOperandText = ""
        secondOperandText = ""
        resultText = nil
        lastOperation = nil
        resetKeypad(allClear: true)
    }

    func input(_ key: CalculatorKey) {
        errorMessage = nil

        switch key {
        case .digit(let digit):
            inputDigit(digit)
        case .decimal:
            inputDecimal()
        case .operation(let operation):
            inputOperation(operation)
        case .equals:
            evaluatePending()
        case .clear:
            resetKeypad(allClear: false)
        case .allClear:
            resetKeypad(allClear: true)
        case .constantPi:
            setOperand(.pi)
        case .constantE:
            setOperand(exp(1))
        }
    }

    func clearHistory() {
        history = []
        historyStore.clear()
    }

    /// Loads a history result back onto the display.
    func restore(_ entry: CalculationHistoryEntry) {
        resetKeypad(allClear: true)
        if let value = entry.value {
            setOperand(value)
        } else {
            displayText = entry.result
            hasNewOperand = true
            displayValue = (try? engine.operand(from: entry.result, at: .current)) ?? 0
        }
        expressionText = entry.expression
        resultText = entry.result
    }

    func copyDisplayToPasteboard() -> String {
        displayText
    }
}

extension CalculatorViewModel {
    private func inputDigit(_ digit: Int) {
        let next = String(digit)
        if isTyping {
            if displayText == "0" {
                displayText = next
            } else if displayText == "-0" {
                displayText = "-\(next)"
            } else {
                displayText += next
            }
        } else {
            displayText = next
            startTyping()
        }
    }

    private func inputDecimal() {
        let separator = engine.decimalSeparator
        if !isTyping {
            displayText = "0\(separator)"
            startTyping()
            return
        }
        guard !displayText.contains("."), !displayText.contains(",") else { return }
        displayText += separator
    }

    private func inputOperation(_ operation: CalculatorOperation) {
        if !operation.isBinary {
            applyUnary(operation)
            return
        }

        if pendingOperation != nil, hasNewOperand {
            evaluatePending()
            guard errorMessage == nil else { return }
        } else if hasNewOperand || storedValue == nil {
            do {
                storedValue = try currentDisplayValue()
            } catch {
                return present(error)
            }
        }

        pendingOperation = operation
        expressionText = "\(engine.formatted(storedValue ?? 0)) \(operation.symbol)"
        isTyping = false
        hasNewOperand = false
    }

    private func applyUnary(_ operation: CalculatorOperation) {
        do {
            let current = try currentDisplayValue()
            let value = try engine.apply(operation, lhs: current)
            setOperand(value)
            appendHistory(expression: "\(operation.symbol)(\(engine.formatted(current)))", value: value)
        } catch {
            present(error)
        }
    }

    private func evaluatePending() {
        guard let operation = pendingOperation, let lhs = storedValue else {
            isTyping = false
            return
        }

        do {
            let rhs = try currentDisplayValue()
            let value = try engine.apply(operation, lhs: lhs, rhs: rhs)
            setOperand(value)
            hasNewOperand = false
            storedValue = value
            pendingOperation = nil
            expressionText = ""
            lastOperation = operation
            resultText = displayText
            appendHistory(
                expression: "\(engine.formatted(lhs)) \(operation.symbol) \(engine.formatted(rhs))",
                value: value
            )
        } catch {
            present(error)
        }
    }

    private func currentDisplayValue() throws(CalculatorError) -> Double {
        isTyping ? try engine.operand(from: displayText, at: .current) : displayValue
    }

    private func startTyping() {
        isTyping = true
        hasNewOperand = true
    }

    /// Shows a number that wasn't typed.
    private func setOperand(_ value: Double) {
        displayValue = value
        displayText = engine.formatted(value)
        isTyping = false
        hasNewOperand = true
        errorMessage = nil
    }

    private func resetKeypad(allClear: Bool) {
        // Without a pending operation, C has nothing to go back to.
        if allClear || pendingOperation == nil {
            storedValue = nil
            pendingOperation = nil
            expressionText = ""
        }
        displayText = "0"
        displayValue = 0
        isTyping = false
        hasNewOperand = false
        errorMessage = nil
    }

    private func present(_ error: Error) {
        errorMessage = error.localizedDescription
        storedValue = nil
        pendingOperation = nil
        expressionText = ""
        displayText = "0"
        displayValue = 0
        isTyping = false
        hasNewOperand = false
        resultText = nil
        lastOperation = nil
    }

    private func appendHistory(expression: String, value: Double) {
        let entry = CalculationHistoryEntry(expression: expression, result: engine.formatted(value), value: value)
        history.insert(entry, at: 0)
        historyStore.save(history)
    }
}
