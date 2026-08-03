import Foundation

/// A recoverable failure raised by a format converter, carrying a message
/// suitable for direct display.
struct ConversionError: Error, Equatable {
    var message: String
    init(_ message: String) { self.message = message }
}

/// A non-JSON format the Convert tool can translate to and from.
enum ConversionFormat: String, CaseIterable, Identifiable {
    case yaml, xml, csv

    var id: String { rawValue }
    var title: String {
        switch self {
        case .yaml: "YAML"
        case .xml: "XML"
        case .csv: "CSV"
        }
    }

    /// Short note on the subset supported, shown in the inspector.
    var limitations: String {
        switch self {
        case .yaml:
            "Block-style maps, sequences, and scalars. No anchors, tags, or full flow syntax."
        case .xml:
            "Attributes fold to '@name' keys; text to '#text'. Numbers become strings on import."
        case .csv:
            "Requires a top-level array of flat objects. Cells are type-inferred on import."
        }
    }
}

/// Direction of a conversion relative to JSON.
enum ConversionDirection: String, CaseIterable, Identifiable {
    /// JSON in, the other format out.
    case fromJSON
    /// The other format in, JSON out.
    case toJSON

    var id: String { rawValue }
}

/// Facade the Convert tool calls: translate `text` between JSON and `format`.
enum JSONConversion {
    static func convert(
        _ text: String,
        format: ConversionFormat,
        direction: ConversionDirection
    ) throws -> String {
        switch direction {
        case .fromJSON:
            let value = try JSONParser.parse(text)
            switch format {
            case .yaml: return YAMLConverter.encode(value)
            case .xml: return XMLConverter.encode(value)
            case .csv: return try CSVConverter.encode(value)
            }
        case .toJSON:
            let value: JSONValue
            switch format {
            case .yaml: value = try YAMLConverter.decode(text)
            case .xml: value = try XMLConverter.decode(text)
            case .csv: value = try CSVConverter.decode(text)
            }
            return JSONWriter.string(from: value, options: .pretty)
        }
    }
}
