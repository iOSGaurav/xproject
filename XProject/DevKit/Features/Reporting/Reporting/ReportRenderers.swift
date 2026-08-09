import Foundation

/// Renders a ``Report`` as GitHub-flavored Markdown.
public enum MarkdownReportRenderer {
    public static func render(_ report: Report) -> String {
        var lines = ["# \(report.title)"]
        if let subtitle = report.subtitle {
            lines.append("")
            lines.append("_\(subtitle)_")
        }
        lines.append("")
        lines.append("_Generated \(Self.dateFormatter.string(from: report.generatedAt))_")

        if !report.metadata.isEmpty {
            lines.append("")
            for pair in report.metadata {
                lines.append("- **\(pair.key):** \(pair.value)")
            }
        }

        for section in report.sections {
            lines.append("")
            lines.append("## \(section.title)")
            for block in section.blocks {
                lines.append("")
                lines.append(render(block))
            }
        }

        return lines.joined(separator: "\n") + "\n"
    }

    private static func render(_ block: ReportBlock) -> String {
        switch block {
        case let .text(text):
            text
        case let .keyValues(pairs):
            pairs.map { "- **\($0.key):** \($0.value)" }.joined(separator: "\n")
        case let .list(items):
            items.map { "- \($0)" }.joined(separator: "\n")
        case let .table(table):
            renderTable(table)
        }
    }

    private static func renderTable(_ table: ReportTable) -> String {
        let escape = { (cell: String) in cell.replacingOccurrences(of: "|", with: "\\|") }
        var rows = ["| \(table.headers.map(escape).joined(separator: " | ")) |"]
        rows.append("| \(table.headers.map { _ in "---" }.joined(separator: " | ")) |")
        for row in table.rows {
            rows.append("| \(row.map(escape).joined(separator: " | ")) |")
        }
        return rows.joined(separator: "\n")
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}

/// Renders a ``Report`` as a self-contained, styled HTML document.
public enum HTMLReportRenderer {
    public static func render(_ report: Report) -> String {
        var body = "<h1>\(escape(report.title))</h1>"
        if let subtitle = report.subtitle {
            body += "<p class=\"subtitle\">\(escape(subtitle))</p>"
        }
        body += "<p class=\"generated\">Generated \(escape(Self.dateFormatter.string(from: report.generatedAt)))</p>"

        if !report.metadata.isEmpty {
            body += "<dl class=\"meta\">"
            for pair in report.metadata {
                body += "<dt>\(escape(pair.key))</dt><dd>\(escape(pair.value))</dd>"
            }
            body += "</dl>"
        }

        for section in report.sections {
            body += "<section><h2>\(escape(section.title))</h2>"
            for block in section.blocks {
                body += render(block)
            }
            body += "</section>"
        }

        return document(title: report.title, body: body)
    }

    private static func render(_ block: ReportBlock) -> String {
        switch block {
        case let .text(text):
            return "<p>\(escape(text))</p>"
        case let .keyValues(pairs):
            let items = pairs.map { "<dt>\(escape($0.key))</dt><dd>\(escape($0.value))</dd>" }.joined()
            return "<dl class=\"meta\">\(items)</dl>"
        case let .list(items):
            return "<ul>\(items.map { "<li>\(escape($0))</li>" }.joined())</ul>"
        case let .table(table):
            return renderTable(table)
        }
    }

    private static func renderTable(_ table: ReportTable) -> String {
        let head = table.headers.map { "<th>\(escape($0))</th>" }.joined()
        let body = table.rows.map { row in
            "<tr>\(row.map { "<td>\(escape($0))</td>" }.joined())</tr>"
        }.joined()
        return "<table><thead><tr>\(head)</tr></thead><tbody>\(body)</tbody></table>"
    }

    private static func document(title: String, body: String) -> String {
        """
        <!DOCTYPE html>
        <html lang="en"><head><meta charset="utf-8">
        <title>\(escape(title))</title>
        <style>
        body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; \
        color: #1d1d1f; max-width: 860px; margin: 40px auto; padding: 0 24px; line-height: 1.5; }
        h1 { font-size: 28px; margin-bottom: 4px; }
        h2 { font-size: 20px; margin-top: 32px; border-bottom: 1px solid #e5e5ea; padding-bottom: 6px; }
        .subtitle { color: #6e6e73; font-size: 16px; margin-top: 0; }
        .generated { color: #8e8e93; font-size: 13px; }
        dl.meta { display: grid; grid-template-columns: max-content 1fr; gap: 4px 16px; }
        dl.meta dt { font-weight: 600; color: #3a3a3c; }
        dl.meta dd { margin: 0; }
        table { border-collapse: collapse; width: 100%; margin: 12px 0; font-size: 14px; }
        th, td { border: 1px solid #e5e5ea; padding: 6px 10px; text-align: left; }
        th { background: #f5f5f7; }
        ul { padding-left: 20px; }
        </style></head><body>\(body)</body></html>
        """
    }

    private static func escape(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}

/// Encodes a ``Report`` as pretty-printed JSON.
public enum JSONReportRenderer {
    public static func render(_ report: Report) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(report)
    }
}

/// Flattens a ``Report``'s structured blocks (tables and key/value lists) into
/// RFC 4180 CSV. Prose and list blocks are emitted as single-column rows.
public enum CSVReportRenderer {
    public static func render(_ report: Report) -> String {
        var rows: [[String]] = []
        rows.append(["Report", report.title])
        for pair in report.metadata {
            rows.append([pair.key, pair.value])
        }

        for section in report.sections {
            rows.append([])
            rows.append(["Section", section.title])
            for block in section.blocks {
                switch block {
                case let .text(text):
                    rows.append([text])
                case let .keyValues(pairs):
                    for pair in pairs {
                        rows.append([pair.key, pair.value])
                    }
                case let .list(items):
                    for item in items {
                        rows.append([item])
                    }
                case let .table(table):
                    rows.append(table.headers)
                    rows.append(contentsOf: table.rows)
                }
            }
        }

        return rows.map { row in row.map(escape).joined(separator: ",") }.joined(separator: "\n") + "\n"
    }

    private static func escape(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }) else {
            return field
        }
        return "\"\(field.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}
