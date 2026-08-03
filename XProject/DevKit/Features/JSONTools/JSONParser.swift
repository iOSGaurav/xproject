import Foundation

/// A parse failure carrying a human-readable message and its source location.
struct JSONParseError: Error, Equatable {
    var message: String
    /// 1-based line number where the error was detected.
    var line: Int
    /// 1-based column number where the error was detected.
    var column: Int

    var localizedDescription: String {
        "Line \(line), column \(column): \(message)"
    }
}

/// A hand-written, order-preserving recursive-descent JSON parser.
///
/// Unlike `JSONSerialization`, it keeps object keys in source order, preserves
/// number lexemes verbatim, and reports the precise line/column of a failure so
/// the editor can point at it.
struct JSONParser {
    private let scalars: [Unicode.Scalar]
    private var index = 0

    private init(_ text: String) {
        scalars = Array(text.unicodeScalars)
    }

    /// Parses `text` into a ``JSONValue`` or throws a positioned ``JSONParseError``.
    static func parse(_ text: String) throws -> JSONValue {
        var parser = JSONParser(text)
        parser.skipWhitespace()
        let value = try parser.parseValue()
        parser.skipWhitespace()
        guard parser.isAtEnd else {
            throw parser.error("Unexpected trailing characters")
        }
        return value
    }

    // MARK: Values

    private mutating func parseValue() throws -> JSONValue {
        guard let scalar = peek() else { throw error("Unexpected end of input") }
        switch scalar {
        case "{": return try parseObject()
        case "[": return try parseArray()
        case "\"": return .string(try parseString())
        case "t", "f": return try parseBool()
        case "n": return try parseNull()
        case "-", "0"..."9": return .number(try parseNumber())
        default: throw error("Unexpected character '\(scalar)'")
        }
    }

    private mutating func parseObject() throws -> JSONValue {
        advance() // consume '{'
        var members: [JSONMember] = []
        skipWhitespace()
        if peek() == "}" { advance(); return .object(members) }

        while true {
            skipWhitespace()
            guard peek() == "\"" else { throw error("Expected a string key") }
            let key = try parseString()
            skipWhitespace()
            guard peek() == ":" else { throw error("Expected ':' after key") }
            advance()
            skipWhitespace()
            let value = try parseValue()
            members.append(JSONMember(key: key, value: value))
            skipWhitespace()
            switch peek() {
            case ",": advance()
            case "}": advance(); return .object(members)
            default: throw error("Expected ',' or '}' in object")
            }
        }
    }

    private mutating func parseArray() throws -> JSONValue {
        advance() // consume '['
        var elements: [JSONValue] = []
        skipWhitespace()
        if peek() == "]" { advance(); return .array(elements) }

        while true {
            skipWhitespace()
            elements.append(try parseValue())
            skipWhitespace()
            switch peek() {
            case ",": advance()
            case "]": advance(); return .array(elements)
            default: throw error("Expected ',' or ']' in array")
            }
        }
    }

    private mutating func parseString() throws -> String {
        advance() // consume opening quote
        var result = ""
        while let scalar = peek() {
            advance()
            switch scalar {
            case "\"":
                return result
            case "\\":
                result.unicodeScalars.append(try parseEscape())
            default:
                result.unicodeScalars.append(scalar)
            }
        }
        throw error("Unterminated string")
    }

    private mutating func parseEscape() throws -> Unicode.Scalar {
        guard let scalar = peek() else { throw error("Unterminated escape sequence") }
        advance()
        switch scalar {
        case "\"": return "\""
        case "\\": return "\\"
        case "/": return "/"
        case "n": return "\n"
        case "t": return "\t"
        case "r": return "\r"
        case "b": return "\u{08}"
        case "f": return "\u{0C}"
        case "u": return try parseUnicodeEscape()
        default: throw error("Invalid escape '\\\(scalar)'")
        }
    }

    private mutating func parseUnicodeEscape() throws -> Unicode.Scalar {
        let code = try readHex4()
        // Handle UTF-16 surrogate pairs (\uD800–\uDBFF followed by \uDC00–\uDFFF).
        if (0xD800...0xDBFF).contains(code) {
            guard peek() == "\\" else { throw error("Expected low surrogate") }
            advance()
            guard peek() == "u" else { throw error("Expected low surrogate") }
            advance()
            let low = try readHex4()
            guard (0xDC00...0xDFFF).contains(low) else { throw error("Invalid low surrogate") }
            let combined = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)
            guard let scalar = Unicode.Scalar(combined) else { throw error("Invalid surrogate pair") }
            return scalar
        }
        guard let scalar = Unicode.Scalar(code) else { throw error("Invalid unicode escape") }
        return scalar
    }

    private mutating func readHex4() throws -> Int {
        var value = 0
        for _ in 0..<4 {
            guard let scalar = peek(), let digit = Character(scalar).hexDigitValue else {
                throw error("Invalid unicode escape")
            }
            value = value * 16 + digit
            advance()
        }
        return value
    }

    private mutating func parseNumber() throws -> String {
        let start = index
        if peek() == "-" { advance() }
        while let scalar = peek(), ("0"..."9").contains(scalar) { advance() }
        if peek() == "." {
            advance()
            while let scalar = peek(), ("0"..."9").contains(scalar) { advance() }
        }
        if peek() == "e" || peek() == "E" {
            advance()
            if peek() == "+" || peek() == "-" { advance() }
            while let scalar = peek(), ("0"..."9").contains(scalar) { advance() }
        }
        let lexeme = String(String.UnicodeScalarView(scalars[start..<index]))
        guard Double(lexeme) != nil else { throw error("Invalid number '\(lexeme)'") }
        return lexeme
    }

    private mutating func parseBool() throws -> JSONValue {
        if match("true") { return .bool(true) }
        if match("false") { return .bool(false) }
        throw error("Invalid literal")
    }

    private mutating func parseNull() throws -> JSONValue {
        if match("null") { return .null }
        throw error("Invalid literal")
    }

    // MARK: Cursor

    private var isAtEnd: Bool { index >= scalars.count }

    private func peek() -> Unicode.Scalar? {
        index < scalars.count ? scalars[index] : nil
    }

    private mutating func advance() {
        index += 1
    }

    private mutating func skipWhitespace() {
        while let scalar = peek(), scalar == " " || scalar == "\t" || scalar == "\n" || scalar == "\r" {
            advance()
        }
    }

    private mutating func match(_ literal: String) -> Bool {
        let literalScalars = Array(literal.unicodeScalars)
        guard index + literalScalars.count <= scalars.count else { return false }
        for (offset, scalar) in literalScalars.enumerated() where scalars[index + offset] != scalar {
            return false
        }
        index += literalScalars.count
        return true
    }

    private func error(_ message: String) -> JSONParseError {
        var line = 1
        var column = 1
        for position in 0..<min(index, scalars.count) {
            if scalars[position] == "\n" {
                line += 1
                column = 1
            } else {
                column += 1
            }
        }
        return JSONParseError(message: message, line: line, column: column)
    }
}
