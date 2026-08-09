import AppKit
import Foundation
import Observation

/// The observable state and behavior of the Reporting section.
///
/// Builds the selected report from live data, exposes a live preview, and
/// exports the current report to the chosen format via a save panel.
@MainActor
@Observable
public final class ReportingStore {
    public var selectedKind: ReportKind = .projects
    public var selectedFormat: ReportFormat = .markdown
    public private(set) var report: Loadable<Report> = .idle
    public private(set) var lastExportURL: URL?
    public var exportError: String?

    private let builder: ReportBuilder
    private let logger = DevKitLogger(category: .app)

    public init(builder: ReportBuilder) {
        self.builder = builder
    }

    /// The Markdown preview of the current report.
    public var previewText: String {
        report.value.map(MarkdownReportRenderer.render) ?? ""
    }

    /// Builds the report for the current selection.
    public func generate() async {
        report = .loading
        let built = await builder.build(selectedKind)
        report = .loaded(built)
        logger.info("Generated \(selectedKind.rawValue) report.")
    }

    /// Exports the current report, prompting for a destination and revealing the
    /// written file in Finder.
    public func export() {
        guard let report = report.value else { return }
        do {
            let data = try ReportExporter.data(for: report, format: selectedFormat)
            let name = "\(selectedKind.rawValue)-report"
            if let url = try ReportSaver.save(data, suggestedName: name, format: selectedFormat) {
                lastExportURL = url
                NSWorkspace.shared.activateFileViewerSelecting([url])
                logger.info("Exported \(selectedKind.rawValue) report to \(url.lastPathComponent).")
            }
        } catch {
            let message = (error as? any DevKitError)?.message ?? "The report could not be exported."
            exportError = message
            logger.error("Report export failed: \(String(describing: error))")
        }
    }
}
