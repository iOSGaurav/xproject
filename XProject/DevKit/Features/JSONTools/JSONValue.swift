import Foundation

/// A single key/value pair in a JSON object, preserving source order.
struct JSONMember: Equatable {
    var key: String
    var value: JSONValue
}

/// An order-preserving, precision-preserving JSON model.
///
/// `JSONSerialization` discards object key order and coerces numbers through
/// `Double`, both of which are unacceptable for a viewer/editor. This model
/// keeps object members in their original order and stores numbers as their
/// verbatim source lexeme, so round-tripping is faithful.
enum JSONValue: Equatable {
    case object([JSONMember])
    case array([JSONValue])
    case string(String)
    /// The number's original source text (e.g. `"1.0"`, `"1e10"`, `"42"`).
    case number(String)
    case bool(Bool)
    case null
}

// MARK: - Description

extension JSONValue {
    /// A human-readable type name for display in trees and stats.
    var typeName: String {
        switch self {
        case .object: "Object"
        case .array: "Array"
        case .string: "String"
        case .number: "Number"
        case .bool: "Boolean"
        case .null: "Null"
        }
    }

    /// The numeric value of a `.number`, parsed on demand for comparisons.
    var doubleValue: Double? {
        if case let .number(lexeme) = self { return Double(lexeme) }
        return nil
    }

    /// A short, single-line preview of a value for collapsed tree rows.
    var previewText: String {
        switch self {
        case let .object(members):
            "{ \(members.count) \(members.count == 1 ? "key" : "keys") }"
        case let .array(elements):
            "[ \(elements.count) \(elements.count == 1 ? "item" : "items") ]"
        case let .string(value):
            "\"\(value)\""
        case let .number(lexeme):
            lexeme
        case let .bool(value):
            value ? "true" : "false"
        case .null:
            "null"
        }
    }
}

// MARK: - Access

extension JSONValue {
    /// The value for `key` when this is an object, else `nil`.
    subscript(key: String) -> JSONValue? {
        guard case let .object(members) = self else { return nil }
        return members.first { $0.key == key }?.value
    }

    /// The element at `index` when this is an array, else `nil`.
    subscript(index: Int) -> JSONValue? {
        guard case let .array(elements) = self, elements.indices.contains(index) else {
            return nil
        }
        return elements[index]
    }
}

// MARK: - Statistics

/// Aggregate metrics about a parsed document, shown in the Viewer inspector.
struct JSONStats: Equatable {
    var nodeCount = 0
    var maxDepth = 0
    var objectCount = 0
    var arrayCount = 0
    var stringCount = 0
    var numberCount = 0
    var boolCount = 0
    var nullCount = 0
}

extension JSONValue {
    /// Walks the tree once to gather aggregate statistics.
    func makeStats() -> JSONStats {
        var stats = JSONStats()
        accumulate(into: &stats, depth: 1)
        return stats
    }

    private func accumulate(into stats: inout JSONStats, depth: Int) {
        stats.nodeCount += 1
        stats.maxDepth = max(stats.maxDepth, depth)
        switch self {
        case let .object(members):
            stats.objectCount += 1
            for member in members { member.value.accumulate(into: &stats, depth: depth + 1) }
        case let .array(elements):
            stats.arrayCount += 1
            for element in elements { element.accumulate(into: &stats, depth: depth + 1) }
        case .string: stats.stringCount += 1
        case .number: stats.numberCount += 1
        case .bool: stats.boolCount += 1
        case .null: stats.nullCount += 1
        }
    }
}
