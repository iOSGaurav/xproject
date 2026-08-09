import Foundation

/// A table in the open SQLite database.
public struct DatabaseTable: Identifiable, Sendable, Hashable {
    public let name: String
    public let rowCount: Int
    public var id: String { name }

    public init(name: String, rowCount: Int) {
        self.name = name
        self.rowCount = rowCount
    }
}

/// The tabular result of a query: ordered columns and string-valued rows.
public struct QueryResult: Sendable, Hashable {
    public let columns: [String]
    public let rows: [[String]]

    public var rowCount: Int { rows.count }
    public var isEmpty: Bool { rows.isEmpty }

    public init(columns: [String], rows: [[String]]) {
        self.columns = columns
        self.rows = rows
    }
}
