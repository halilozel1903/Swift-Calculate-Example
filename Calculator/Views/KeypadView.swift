//
//  KeypadView.swift
//  Calculator
//

import SwiftUI

/// Standard keypad, with the scientific keys next to it or above it.
struct KeypadView: View {
    enum Scientific {
        case hidden, leading, above
    }

    let clearTitle: String
    let decimalSeparator: String
    let scientific: Scientific
    let onKey: (CalculatorKey) -> Void

    private let spacing: CGFloat = 8

    private let basicRows: [[CalculatorKey]] = [
        [.allClear, .operation(.negate), .operation(.percent), .operation(.division)],
        [.digit(7), .digit(8), .digit(9), .operation(.multiplication)],
        [.digit(4), .digit(5), .digit(6), .operation(.subtraction)],
        [.digit(1), .digit(2), .digit(3), .operation(.addition)],
        [.digit(0), .decimal, .equals]
    ]

    private let scientificRows: [[CalculatorKey]] = [
        [.operation(.squareRoot), .operation(.square), .operation(.reciprocal)],
        [.operation(.power), .operation(.exp), .operation(.tenPow)],
        [.operation(.sine), .operation(.cosine), .operation(.tangent)],
        [.operation(.naturalLog), .operation(.log10)],
        [.constantPi, .constantE]
    ]

    var body: some View {
        switch scientific {
        case .hidden:
            basicKeys
        case .leading:
            HStack(spacing: spacing * 2) {
                scientificKeys
                basicKeys
            }
        case .above:
            VStack(spacing: spacing * 2) {
                scientificKeys
                basicKeys
            }
        }
    }

    private var basicKeys: some View {
        Grid(horizontalSpacing: spacing, verticalSpacing: spacing) {
            ForEach(basicRows, id: \.self) { row in
                GridRow {
                    ForEach(row, id: \.self) { key in
                        button(key)
                            .gridCellColumns(key == .digit(0) ? 2 : 1)
                    }
                }
            }
        }
    }

    private var scientificKeys: some View {
        VStack(spacing: spacing) {
            ForEach(scientificRows, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(row, id: \.self) { key in
                        button(key)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func button(_ key: CalculatorKey) -> some View {
        switch key {
        case .allClear where clearTitle == "C":
            KeyButton(key: .clear) { onKey(.clear) }
        case .decimal:
            KeyButton(key: key, titleOverride: decimalSeparator) { onKey(key) }
        default:
            KeyButton(key: key) { onKey(key) }
        }
    }
}

#Preview {
    KeypadView(clearTitle: "AC", decimalSeparator: ".", scientific: .above, onKey: { _ in })
        .padding()
}
