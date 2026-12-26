//
//  CalculationHistoryEntry.swift
//  Calculator
//

import Foundation

/// One completed calculation kept for the history list.
nonisolated struct CalculationHistoryEntry: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let expression: String
    let result: String
    /// The exact result. Entries from older versions don't have it.
    let value: Double?
    let createdAt: Date

    init(
        id: UUID = UUID(),
        expression: String,
        result: String,
        value: Double? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.expression = expression
        self.result = result
        self.value = value
        self.createdAt = createdAt
    }
}
