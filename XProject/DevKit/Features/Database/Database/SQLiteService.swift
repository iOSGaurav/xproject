import Foundation

/// Reads a SQLite database through the `sqlite3` command-line shell.
///
/// The database is always opened `-readonly`, so browsing and ad-hoc queries can
/// never mutate the user's file. Results come back as `-csv -header` output and
/// are parsed with ``CSVParser``, which preserves column order (unlike JSON
/// object output).
public enum SQLiteService {
    private static let sqlite3 = "/usr/bin/sqlite3"

    public enum DatabaseError: DevKitError {
        case queryFailed(String)

        public var code: String { "database.query.failed" }
        public var message: String {
            switch self {
            case let .queryFailed(reason):
                reason.isEmpty ? "The query could not be run." : reason
            }
        }
    }

    /// Lists user tables with their row counts.
    public static func tables(file: String) async throws -> [DatabaseTable] {
        let listing = try await query(
            file: file,
            sql: "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name;"
        )

        var tables: [DatabaseTable] = []
        for row in listing.rows {
            guard let name = row.first, !name.isEmpty else { continue }
            let count = await (try? rowCount(file: file, table: name)) ?? 0
            tables.append(DatabaseTable(name: name, rowCount: count))
        }
        return tables
    }

    public static func rowCount(file: String, table: String) async throws -> Int {
        let result = try await query(file: file, sql: "SELECT COUNT(*) FROM \"\(table)\";")
        return Int(result.rows.first?.first ?? "0") ?? 0
    }

    /// Runs an arbitrary (read-only) query and returns its result grid.
    public static func query(file: String, sql: String) async throws -> QueryResult {
        let result = try await ProcessService.run(
            executablePath: sqlite3,
            arguments: ["-readonly", "-csv", "-header", "-batch", file, sql]
        )
        guard result.succeeded else {
            throw DatabaseError.queryFailed(
                result.standardError.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }

        let parsed = CSVParser.parse(result.standardOutput)
        guard let header = parsed.first else {
            return QueryResult(columns: [], rows: [])
        }
        return QueryResult(columns: header, rows: Array(parsed.dropFirst()))
    }
}
