import AppKit
import Foundation
import UniformTypeIdentifiers

/// Errors raised while exporting a report.
public enum ReportExportError: DevKitError {
    case pdfGenerationFailed
    case writeFailed(String)

    public var code: String {
        switch self {
        case .pdfGenerationFailed: "reporting.export.pdfFailed"
        case .writeFailed: "reporting.export.writeFailed"
        }
    }

    public var message: String {
        switch self {
        case .pdfGenerationFailed: "The report could not be rendered to PDF."
        case .writeFailed: "The report could not be written to disk."
        }
    }

    public var underlyingDescription: String? {
        switch self {
        case .pdfGenerationFailed: nil
        case let .writeFailed(reason): reason
        }
    }
}

/// Turns a ``Report`` into the bytes of a chosen ``ReportFormat``.
///
/// Main-actor because PDF rendering is; the text formats are pure and could run
/// anywhere, but a single entry point keeps call sites simple.
@MainActor
public enum ReportExporter {
    public static func data(for report: Report, format: ReportFormat) throws -> Data {
        switch format {
        case .markdown: Data(MarkdownReportRenderer.render(report).utf8)
        case .html: Data(HTMLReportRenderer.render(report).utf8)
        case .json: try JSONReportRenderer.render(report)
        case .csv: Data(CSVReportRenderer.render(report).utf8)
        case .pdf: try PDFReportRenderer.render(report)
        }
    }

    public static func contentType(for format: ReportFormat) -> UTType {
        switch format {
        case .markdown: UTType(filenameExtension: "md") ?? .plainText
        case .html: .html
        case .json: .json
        case .csv: .commaSeparatedText
        case .pdf: .pdf
        }
    }
}

/// Presents a save panel and writes exported report data to the chosen file.
@MainActor
public enum ReportSaver {
    /// Prompts for a destination and writes `data`. Returns the written URL, or
    /// `nil` if the user cancelled.
    @discardableResult
    public static func save(
        _ data: Data,
        suggestedName: String,
        format: ReportFormat
    ) throws -> URL? {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(suggestedName).\(format.fileExtension)"
        panel.allowedContentTypes = [ReportExporter.contentType(for: format)]
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false

        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            throw ReportExportError.writeFailed(String(describing: error))
        }
    }
}
