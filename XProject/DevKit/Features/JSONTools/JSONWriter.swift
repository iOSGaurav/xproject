import Foundation

/// Serializes a ``JSONValue`` back into text.
///
/// Supports pretty-printing with a configurable indent, compact minification,
/// and optional recursive key sorting. Numbers are emitted from their preserved
/// source lexeme, so faithful round-tripping is the default.
enum JSONWriter {
    struct Options {
        /// When `nil`, output is minified. Otherwise the number of spaces per level.
        var indent: Int? = 2
        /// Sort object keys alphabetically at every level.
        var sortKeys = false

        static let pretty = Options(indent: 2, sortKeys: false)
        static let minified = Options(indent: nil, sortKeys: false)
    }

    static func string(from value: JSONValue, options: Options = .pretty) -> String {
        var output = ""
        write(value, into: &output, options: options, level: 0)
        return output
    }

    private static func write(
        _ value: JSONValue,
        into output: inout String,
        options: Options,
        level: Int
    ) {
        switch value {
        case let .object(members):
            writeObject(members, into: &output, options: options, level: level)
        case let .array(elements):
            writeArray(elements, into: &output, options: options, level: level)
        case let .string(string):
            output += encode(string)
        case let .number(lexeme):
            output += lexeme
        case let .bool(bool):
            output += bool ? "true" : "false"
        case .null:
            output += "null"
        }
    }

    private static func writeObject(
        _ members: [JSONMember],
        into output: inout String,
        options: Options,
        level: Int
    ) {
        guard !members.isEmpty else { output += "{}"; return }
        let ordered = options.sortKeys ? members.sorted { $0.key < $1.key } : members
        output += "{"
        let inner = level + 1
        for (offset, member) in ordered.enumerated() {
            if offset > 0 { output += "," }
            newline(&output, options: options, level: inner)
            output += encode(member.key)
            output += options.indent == nil ? ":" : ": "
            write(member.value, into: &output, options: options, level: inner)
        }
        newline(&output, options: options, level: level)
        output += "}"
    }

    private static func writeArray(
        _ elements: [JSONValue],
        into output: inout String,
        options: Options,
        level: Int
    ) {
        guard !elements.isEmpty else { output += "[]"; return }
        output += "["
        let inner = level + 1
        for (offset, element) in elements.enumerated() {
            if offset > 0 { output += "," }
            newline(&output, options: options, level: inner)
            write(element, into: &output, options: options, level: inner)
        }
        newline(&output, options: options, level: level)
        output += "]"
    }

    private static func newline(_ output: inout String, options: Options, level: Int) {
        guard let indent = options.indent else { return }
        output += "\n"
        output += String(repeating: " ", count: indent * level)
    }

    /// Encodes a Swift string as a quoted, escaped JSON string literal.
    static func encode(_ string: String) -> String {
        var result = "\""
        for scalar in string.unicodeScalars {
            switch scalar {
            case "\"": result += "\\\""
            case "\\": result += "\\\\"
            case "\n": result += "\\n"
            case "\t": result += "\\t"
            case "\r": result += "\\r"
            case "\u{08}": result += "\\b"
            case "\u{0C}": result += "\\f"
            case let other where other.value < 0x20:
                result += String(format: "\\u%04x", other.value)
            default:
                result.unicodeScalars.append(scalar)
            }
        }
        result += "\""
        return result
    }
}
