import Foundation

/// Converts between a JSON array-of-objects and RFC-4180 CSV.
///
/// Only tabular JSON (an array whose elements are flat objects) can be encoded;
/// anything else reports a clear error. Nested values inside a row are emitted
/// as minified JSON text. On decode, cell values are type-inferred
/// (number / boolean / null / string).
enum CSVConverter {
    static func encode(_ value: JSONValue) throws -> String {
        guard case let .array(rows) = value else {
            throw ConversionError("CSV export needs a top-level array of objects")
        }
        guard !rows.isEmpty else { return "" }

        // Column order = keys in first-seen order across all rows.
        var columns: [String] = []
        for row in rows {
            guard case let .object(members) = row else {
                throw ConversionError("Every array element must be an object to export as CSV")
            }
            for member in members where !columns.contains(member.key) {
                columns.append(member.key)
            }
        }

        var lines = [columns.map(escapeField).joined(separator: ",")]
        for row in rows {
            let cells = columns.map { column in
                escapeField(cell(for: row[column]))
            }
            lines.append(cells.joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    static func decode(_ text: String) throws -> JSONValue {
        let records = parseRecords(text)
        guard let header = records.first else { return .array([]) }
        let rows = records.dropFirst().map { fields -> JSONValue in
            var members: [JSONMember] = []
            for (index, column) in header.enumerated() {
                let raw = index < fields.count ? fields[index] : ""
                members.append(JSONMember(key: column, value: infer(raw)))
            }
            return .object(members)
        }
        return .array(Array(rows))
    }

    // MARK: Encoding helpers

    private static func cell(for value: JSONValue?) -> String {
        switch value {
        case nil, .null: return ""
        case let .string(string): return string
        case let .number(lexeme): return lexeme
        case let .bool(bool): return bool ? "true" : "false"
        case .object, .array:
            return JSONWriter.string(from: value!, options: .minified)
        }
    }

    private static func escapeField(_ field: String) -> String {
        guard field.contains(",") || field.contains("\"") || field.contains("\n") || field.contains("\r") else {
            return field
        }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    // MARK: Decoding helpers

    private static func infer(_ raw: String) -> JSONValue {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        switch trimmed.lowercased() {
        case "": return .null
        case "true": return .bool(true)
        case "false": return .bool(false)
        case "null": return .null
        default: break
        }
        if Double(trimmed) != nil, trimmed.rangeOfCharacter(from: CharacterSet(charactersIn: "eE.-+0123456789").inverted) == nil {
            return .number(trimmed)
        }
        return .string(raw)
    }

    /// A minimal RFC-4180 record splitter that honors quoted fields and
    /// embedded commas, quotes, and newlines.
    private static func parseRecords(_ text: String) -> [[String]] {
        var records: [[String]] = []
        var fields: [String] = []
        var field = ""
        var insideQuotes = false
        let scalars = Array(text)
        var index = 0

        func endField() { fields.append(field); field = "" }
        func endRecord() { endField(); records.append(fields); fields = [] }

        while index < scalars.count {
            let char = scalars[index]
            if insideQuotes {
                if char == "\"" {
                    if index + 1 < scalars.count, scalars[index + 1] == "\"" {
                        field.append("\"")
                        index += 1
                    } else {
                        insideQuotes = false
                    }
                } else {
                    field.append(char)
                }
            } else {
                switch char {
                case "\"": insideQuotes = true
                case ",": endField()
                case "\n": endRecord()
                case "\r": break // handled by the following \n, or ignored
                default: field.append(char)
                }
            }
            index += 1
        }
        // Flush the trailing record unless the input ended on a clean newline.
        if !field.isEmpty || !fields.isEmpty { endRecord() }
        return records.filter { !($0.count == 1 && $0[0].isEmpty) }
    }
}
