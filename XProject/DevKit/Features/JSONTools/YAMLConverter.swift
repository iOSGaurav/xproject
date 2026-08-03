import Foundation

/// Converts between ``JSONValue`` and a common subset of block-style YAML.
///
/// Encoding always succeeds. Decoding understands indentation-based mappings and
/// sequences, plain and quoted scalars, `null`/`~`, booleans, numbers, and empty
/// `{}` / `[]`. It does not implement anchors, tags, or the full flow grammar.
enum YAMLConverter {
    // MARK: Encoding

    static func encode(_ value: JSONValue) -> String {
        switch value {
        case .object, .array:
            return emit(value, indent: 0)
        default:
            return scalar(value)
        }
    }

    private static func emit(_ value: JSONValue, indent: Int) -> String {
        let pad = String(repeating: "  ", count: indent)
        switch value {
        case let .object(members):
            guard !members.isEmpty else { return "\(pad){}" }
            return members.map { member in
                line(pad: pad, key: member.key, value: member.value, indent: indent)
            }.joined(separator: "\n")

        case let .array(elements):
            guard !elements.isEmpty else { return "\(pad)[]" }
            return elements.map { value in
                sequenceItem(pad: pad, value: value, indent: indent)
            }.joined(separator: "\n")

        default:
            return "\(pad)\(scalar(value))"
        }
    }

    private static func line(pad: String, key: String, value: JSONValue, indent: Int) -> String {
        let renderedKey = keyText(key)
        switch value {
        case let .object(members) where !members.isEmpty:
            return "\(pad)\(renderedKey):\n\(emit(value, indent: indent + 1))"
        case let .array(elements) where !elements.isEmpty:
            return "\(pad)\(renderedKey):\n\(emit(value, indent: indent + 1))"
        default:
            return "\(pad)\(renderedKey): \(scalar(value))"
        }
    }

    private static func sequenceItem(pad: String, value: JSONValue, indent: Int) -> String {
        switch value {
        case let .object(members) where !members.isEmpty:
            return "\(pad)-\n\(emit(value, indent: indent + 1))"
        case let .array(elements) where !elements.isEmpty:
            return "\(pad)-\n\(emit(value, indent: indent + 1))"
        default:
            return "\(pad)- \(scalar(value))"
        }
    }

    private static func keyText(_ key: String) -> String {
        needsQuoting(key) ? "\"\(escape(key))\"" : key
    }

    private static func scalar(_ value: JSONValue) -> String {
        switch value {
        case let .string(string):
            return needsQuoting(string) ? "\"\(escape(string))\"" : string
        case let .number(lexeme):
            return lexeme
        case let .bool(bool):
            return bool ? "true" : "false"
        case .null:
            return "null"
        case .object(let m) where m.isEmpty:
            return "{}"
        case .array(let a) where a.isEmpty:
            return "[]"
        default:
            return "" // containers are handled before reaching here
        }
    }

    private static func needsQuoting(_ text: String) -> Bool {
        if text.isEmpty { return true }
        let reserved: Set<Character> = [":", "#", "-", "?", "&", "*", "!", "|", ">", "'", "\"", "%", "@", "`", "{", "}", "[", "]", ","]
        if let first = text.first, reserved.contains(first) { return true }
        if text.contains(": ") || text.hasSuffix(":") || text.contains(" #") { return true }
        if text.contains("\n") || text.first == " " || text.last == " " { return true }
        switch text.lowercased() {
        case "true", "false", "null", "~", "yes", "no": return true
        default: break
        }
        return Double(text) != nil
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
    }

    // MARK: Decoding

    private struct Line { var indent: Int; var text: String }

    static func decode(_ text: String) throws -> JSONValue {
        let lines = normalize(text)
        guard !lines.isEmpty else { return .null }
        return try parseBlock(lines[...])
    }

    private static func normalize(_ text: String) -> [Line] {
        text.split(separator: "\n", omittingEmptySubsequences: false).compactMap { raw -> Line? in
            let stripped = stripComment(String(raw))
            let trimmed = stripped.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed == "---" || trimmed == "..." { return nil }
            let indent = stripped.prefix { $0 == " " }.count
            return Line(indent: indent, text: trimmed)
        }
    }

    /// Removes a trailing ` # comment` that sits outside of quotes.
    private static func stripComment(_ text: String) -> String {
        var insideSingle = false
        var insideDouble = false
        let characters = Array(text)
        for (index, char) in characters.enumerated() {
            switch char {
            case "'" where !insideDouble: insideSingle.toggle()
            case "\"" where !insideSingle: insideDouble.toggle()
            case "#" where !insideSingle && !insideDouble:
                if index == 0 || characters[index - 1] == " " {
                    return String(characters[..<index])
                }
            default: break
            }
        }
        return text
    }

    private static func parseBlock(_ lines: ArraySlice<Line>) throws -> JSONValue {
        guard let first = lines.first else { return .null }
        let base = first.indent

        if first.text == "-" || first.text.hasPrefix("- ") {
            return try parseSequence(lines, base: base)
        }
        return try parseMapping(lines, base: base)
    }

    private static func parseSequence(_ lines: ArraySlice<Line>, base: Int) throws -> JSONValue {
        var elements: [JSONValue] = []
        var index = lines.startIndex
        while index < lines.endIndex, lines[index].indent == base,
              lines[index].text == "-" || lines[index].text.hasPrefix("- ") {
            let marker = lines[index]
            let rest = String(marker.text.dropFirst(1)).trimmingCharacters(in: .whitespaces)
            var itemLines: [Line] = []
            if !rest.isEmpty {
                // The content column is where the item's first token begins.
                let contentColumn = base + (marker.text.count - marker.text.drop(while: { $0 == "-" || $0 == " " }).count)
                itemLines.append(Line(indent: contentColumn, text: rest))
            }
            index = lines.index(after: index)
            while index < lines.endIndex, lines[index].indent > base {
                itemLines.append(lines[index])
                index = lines.index(after: index)
            }
            elements.append(itemLines.isEmpty ? .null : try parseBlock(itemLines[...]))
        }
        return .array(elements)
    }

    private static func parseMapping(_ lines: ArraySlice<Line>, base: Int) throws -> JSONValue {
        var members: [JSONMember] = []
        var index = lines.startIndex
        while index < lines.endIndex, lines[index].indent == base {
            let (key, valueText) = try splitKeyValue(lines[index].text)
            index = lines.index(after: index)
            if valueText.isEmpty {
                var childLines: [Line] = []
                while index < lines.endIndex, lines[index].indent > base {
                    childLines.append(lines[index])
                    index = lines.index(after: index)
                }
                let value = childLines.isEmpty ? JSONValue.null : try parseBlock(childLines[...])
                members.append(JSONMember(key: key, value: value))
            } else {
                members.append(JSONMember(key: key, value: parseScalar(valueText)))
            }
        }
        return .object(members)
    }

    private static func splitKeyValue(_ text: String) throws -> (key: String, value: String) {
        if let range = text.range(of: ": ") {
            let key = unquote(String(text[..<range.lowerBound]).trimmingCharacters(in: .whitespaces))
            let value = String(text[range.upperBound...]).trimmingCharacters(in: .whitespaces)
            return (key, value)
        }
        if text.hasSuffix(":") {
            return (unquote(String(text.dropLast()).trimmingCharacters(in: .whitespaces)), "")
        }
        throw ConversionError("Invalid YAML mapping line: '\(text)'")
    }

    private static func parseScalar(_ text: String) -> JSONValue {
        if text == "{}" { return .object([]) }
        if text == "[]" { return .array([]) }
        if (text.hasPrefix("\"") && text.hasSuffix("\"") && text.count >= 2) ||
           (text.hasPrefix("'") && text.hasSuffix("'") && text.count >= 2) {
            return .string(unquote(text))
        }
        switch text.lowercased() {
        case "null", "~", "": return .null
        case "true", "yes": return .bool(true)
        case "false", "no": return .bool(false)
        default: break
        }
        if Double(text) != nil,
           text.rangeOfCharacter(from: CharacterSet(charactersIn: "eE.-+0123456789").inverted) == nil {
            return .number(text)
        }
        return .string(text)
    }

    private static func unquote(_ text: String) -> String {
        guard text.count >= 2 else { return text }
        if text.hasPrefix("\"") && text.hasSuffix("\"") {
            let inner = String(text.dropFirst().dropLast())
            return inner.replacingOccurrences(of: "\\\"", with: "\"")
                .replacingOccurrences(of: "\\n", with: "\n")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }
        if text.hasPrefix("'") && text.hasSuffix("'") {
            return String(text.dropFirst().dropLast()).replacingOccurrences(of: "''", with: "'")
        }
        return text
    }
}
