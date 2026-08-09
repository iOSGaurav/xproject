import Foundation

/// A structured, format-agnostic report.
///
/// Features build a `Report` from their data; renderers turn it into Markdown,
/// HTML, JSON, CSV, or PDF. Keeping the model separate from any output format is
/// what lets one report be exported to all of them.
public struct Report: Sendable, Codable, Hashable {
    public var title: String
    public var subtitle: String?
    public var generatedAt: Date
    /// Header key/value pairs shown near the top (counts, versions, scope…).
    public var metadata: [ReportKeyValue]
    public var sections: [ReportSection]

    public init(
        title: String,
        subtitle: String? = nil,
        generatedAt: Date = Date(),
        metadata: [ReportKeyValue] = [],
        sections: [ReportSection] = []
    ) {
        self.title = title
        self.subtitle = subtitle
        self.generatedAt = generatedAt
        self.metadata = metadata
        self.sections = sections
    }
}

/// A titled group of content blocks.
public struct ReportSection: Sendable, Codable, Hashable, Identifiable {
    public var id: String
    public var title: String
    public var blocks: [ReportBlock]

    public init(id: String = UUID().uuidString, title: String, blocks: [ReportBlock]) {
        self.id = id
        self.title = title
        self.blocks = blocks
    }
}

/// A single piece of report content.
public enum ReportBlock: Sendable, Codable, Hashable {
    case text(String)
    case keyValues([ReportKeyValue])
    case list([String])
    case table(ReportTable)
}

/// A labeled value used in metadata and key/value blocks.
public struct ReportKeyValue: Sendable, Codable, Hashable {
    public var key: String
    public var value: String

    public init(key: String, value: String) {
        self.key = key
        self.value = value
    }
}

/// A tabular block: a header row and zero or more data rows.
///
/// Rows are stored as plain strings; the invariant that every row has
/// `headers.count` columns is enforced by ``init(headers:rows:)``, which pads or
/// trims rows so renderers never have to defend against ragged input.
public struct ReportTable: Sendable, Codable, Hashable {
    public let headers: [String]
    public let rows: [[String]]

    public init(headers: [String], rows: [[String]]) {
        self.headers = headers
        let width = headers.count
        self.rows = rows.map { row in
            if row.count == width { return row }
            if row.count > width { return Array(row.prefix(width)) }
            return row + Array(repeating: "", count: width - row.count)
        }
    }
}

/// An output format a ``Report`` can be rendered to.
public enum ReportFormat: String, Sendable, CaseIterable, Identifiable {
    case markdown
    case html
    case json
    case csv
    case pdf

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .markdown: "Markdown"
        case .html: "HTML"
        case .json: "JSON"
        case .csv: "CSV"
        case .pdf: "PDF"
        }
    }

    public var fileExtension: String {
        switch self {
        case .markdown: "md"
        case .html: "html"
        case .json: "json"
        case .csv: "csv"
        case .pdf: "pdf"
        }
    }

    public var systemImage: String {
        switch self {
        case .markdown: "text.alignleft"
        case .html: "chevron.left.forwardslash.chevron.right"
        case .json: "curlybraces"
        case .csv: "tablecells"
        case .pdf: "doc.richtext"
        }
    }
}
