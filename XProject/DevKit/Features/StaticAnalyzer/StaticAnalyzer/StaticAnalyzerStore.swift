import AppKit
import Foundation
import Observation

/// The observable state and behavior of the Static Analyzer section.
///
/// Lets the user pick a folder, runs the analyzer off the main actor, filters
/// findings by severity, opens a finding's file, and exports the results through
/// the shared reporting pipeline.
@MainActor
@Observable
public final class StaticAnalyzerStore {
    public private(set) var rootPath: String?
    public private(set) var report: Loadable<AnalysisReport> = .idle
    public var activeSeverities: Set<AnalysisSeverity> = Set(AnalysisSeverity.allCases)
    public var exportError: String?

    private let logger = DevKitLogger(category: .analyzer)

    public init() {}

    // MARK: Folder selection

    /// Prompts for a directory and analyzes it.
    public func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Analyze"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        rootPath = url.path
        Task { await analyze() }
    }

    public func rescan() async {
        await analyze()
    }

    private func analyze() async {
        guard let rootPath else { return }
        report = .loading
        let result = await Task.detached(priority: .userInitiated) {
            ProjectAnalyzer.analyze(rootPath: rootPath)
        }.value
        report = .loaded(result)
        logger.info("Analyzed \(result.scannedFileCount) files → \(result.findings.count) findings.")
    }

    // MARK: Filtering

    public func isSeverityActive(_ severity: AnalysisSeverity) -> Bool {
        activeSeverities.contains(severity)
    }

    public func toggleSeverity(_ severity: AnalysisSeverity) {
        if activeSeverities.contains(severity) {
            activeSeverities.remove(severity)
        } else {
            activeSeverities.insert(severity)
        }
    }

    /// Findings grouped by file, filtered to the active severities.
    public var filteredByFile: [(relativePath: String, findings: [AnalysisFinding])] {
        guard let report = report.value else { return [] }
        return report.byFile.compactMap { group in
            let filtered = group.findings.filter { activeSeverities.contains($0.severity) }
            return filtered.isEmpty ? nil : (group.relativePath, filtered)
        }
    }

    public var filteredCount: Int {
        filteredByFile.reduce(0) { $0 + $1.findings.count }
    }

    // MARK: Actions

    /// Opens the finding's file in the default editor.
    public func open(_ finding: AnalysisFinding) {
        NSWorkspace.shared.open(URL(fileURLWithPath: finding.filePath))
    }

    /// Exports the analysis as a report in the chosen format.
    public func export(as format: ReportFormat) {
        guard let analysis = report.value else { return }
        do {
            let report = Self.makeReport(from: analysis)
            let data = try ReportExporter.data(for: report, format: format)
            if let url = try ReportSaver.save(data, suggestedName: "analysis-report", format: format) {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        } catch {
            exportError = (error as? any DevKitError)?.message ?? "The report could not be exported."
            logger.error("Analysis export failed: \(String(describing: error))")
        }
    }

    private static func makeReport(from analysis: AnalysisReport) -> Report {
        let ruleRows = AnalysisRuleCatalog.all.compactMap { rule -> [String]? in
            let count = analysis.count(forRuleID: rule.id)
            return count > 0 ? [rule.name, rule.severity.title, "\(count)"] : nil
        }
        let findingRows = analysis.findings
            .sorted { lhs, rhs in
                lhs.severity != rhs.severity
                    ? lhs.severity > rhs.severity
                    : lhs.relativePath < rhs.relativePath
            }
            .map { [$0.severity.title, $0.ruleName, $0.relativePath, "\($0.line)", $0.message] }

        return Report(
            title: "Static Analysis Report",
            subtitle: analysis.rootPath,
            metadata: [
                ReportKeyValue(key: "Files Scanned", value: "\(analysis.scannedFileCount)"),
                ReportKeyValue(key: "Findings", value: "\(analysis.findings.count)"),
                ReportKeyValue(key: "Errors", value: "\(analysis.count(for: .error))"),
                ReportKeyValue(key: "Warnings", value: "\(analysis.count(for: .warning))"),
                ReportKeyValue(key: "Info", value: "\(analysis.count(for: .info))"),
                ReportKeyValue(key: "Duration", value: String(format: "%.2fs", analysis.duration)),
            ],
            sections: [
                ReportSection(title: "Summary by Rule", blocks: [
                    .table(ReportTable(headers: ["Rule", "Severity", "Count"], rows: ruleRows)),
                ]),
                ReportSection(title: "Findings", blocks: [
                    .table(ReportTable(
                        headers: ["Severity", "Rule", "File", "Line", "Message"],
                        rows: findingRows
                    )),
                ]),
            ]
        )
    }
}
