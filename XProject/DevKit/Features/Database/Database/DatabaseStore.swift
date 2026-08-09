import AppKit
import Foundation
import Observation

/// The observable state and behavior of the SQLite Database browser.
@MainActor
@Observable
public final class DatabaseStore {
    public private(set) var filePath: String?
    public private(set) var fileName: String?
    public private(set) var tables: Loadable<[DatabaseTable]> = .idle
    public var selectedTable: String?
    public var queryText = ""
    public private(set) var result: Loadable<QueryResult> = .idle
    public var exportError: String?

    private let logger = DevKitLogger(category: .persistence)

    public init() {}

    // MARK: File

    public func openFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Open"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        filePath = url.path
        fileName = url.lastPathComponent
        selectedTable = nil
        result = .idle
        queryText = ""
        Task { await loadTables() }
    }

    public func loadTables() async {
        guard let filePath else { return }
        tables = .loading
        do {
            tables = try await .loaded(SQLiteService.tables(file: filePath))
        } catch {
            tables = .failed(wrap(error, code: "database.tables.failed"))
        }
    }

    // MARK: Query

    public func selectTable(_ table: DatabaseTable) {
        selectedTable = table.name
        queryText = "SELECT * FROM \"\(table.name)\" LIMIT 200;"
        Task { await runQuery() }
    }

    public var canRun: Bool {
        filePath != nil
            && !queryText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !result.isLoading
    }

    public func runQuery() async {
        guard let filePath else { return }
        let sql = queryText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sql.isEmpty else { return }
        result = .loading
        do {
            result = try await .loaded(SQLiteService.query(file: filePath, sql: sql))
        } catch {
            result = .failed(wrap(error, code: "database.query.failed"))
        }
    }

    // MARK: Export

    public func exportResult(as format: ReportFormat) {
        guard let queryResult = result.value else { return }
        let report = Report(
            title: "Query Result",
            subtitle: fileName,
            metadata: [ReportKeyValue(key: "Rows", value: "\(queryResult.rowCount)")],
            sections: [ReportSection(title: "Result", blocks: [
                .table(ReportTable(headers: queryResult.columns, rows: queryResult.rows)),
            ])]
        )
        do {
            let data = try ReportExporter.data(for: report, format: format)
            if let url = try ReportSaver.save(data, suggestedName: "query-result", format: format) {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        } catch {
            exportError = (error as? any DevKitError)?.message ?? "The result could not be exported."
            logger.error("Query export failed: \(String(describing: error))")
        }
    }

    private func wrap(_ error: any Error, code: String) -> any DevKitError {
        (error as? any DevKitError) ?? GenericError(code: code, wrapping: error)
    }
}
