import Foundation

/// One result of evaluating a JSONPath query: the matched value and its
/// canonical path from the root.
struct JSONPathMatch: Equatable {
    var path: String
    var value: JSONValue
}

/// Evaluates a pragmatic subset of JSONPath against a ``JSONValue``.
///
/// Supported syntax:
/// - `$` root
/// - `.key` / `['key']` / `["key"]` child access
/// - `[index]` array index (negative indexes count from the end)
/// - `.*` / `[*]` wildcard over all children
/// - `..key` recursive descent for a key, `..*` recursive descent over all nodes
///
/// Not supported: slices, filter expressions, unions.
enum JSONPathEngine {
    enum EvaluationError: Error, Equatable {
        case syntax(String)

        var message: String {
            switch self {
            case let .syntax(detail): detail
            }
        }
    }

    static func evaluate(_ query: String, on root: JSONValue) throws -> [JSONPathMatch] {
        let steps = try parse(query)
        var matches = [JSONPathMatch(path: "$", value: root)]
        for step in steps {
            matches = matches.flatMap { apply(step, to: $0) }
        }
        return matches
    }

    // MARK: Steps

    private enum Step: Equatable {
        case child(String)
        case index(Int)
        case allChildren
        case recursiveChild(String)
        case recursiveAll
    }

    private static func apply(_ step: Step, to match: JSONPathMatch) -> [JSONPathMatch] {
        switch step {
        case let .child(name):
            guard let value = match.value[name] else { return [] }
            return [JSONPathMatch(path: match.path + childSuffix(name), value: value)]

        case let .index(rawIndex):
            guard case let .array(elements) = match.value else { return [] }
            let resolved = rawIndex < 0 ? elements.count + rawIndex : rawIndex
            guard elements.indices.contains(resolved) else { return [] }
            return [JSONPathMatch(path: "\(match.path)[\(resolved)]", value: elements[resolved])]

        case .allChildren:
            return directChildren(of: match)

        case let .recursiveChild(name):
            return descendants(of: match).filter { childKey($0.path) == name }

        case .recursiveAll:
            return descendants(of: match)
        }
    }

    private static func directChildren(of match: JSONPathMatch) -> [JSONPathMatch] {
        switch match.value {
        case let .object(members):
            return members.map {
                JSONPathMatch(path: match.path + childSuffix($0.key), value: $0.value)
            }
        case let .array(elements):
            return elements.enumerated().map {
                JSONPathMatch(path: "\(match.path)[\($0.offset)]", value: $0.element)
            }
        default:
            return []
        }
    }

    /// Every descendant of `match` in document order, excluding `match` itself.
    private static func descendants(of match: JSONPathMatch) -> [JSONPathMatch] {
        var result: [JSONPathMatch] = []
        for child in directChildren(of: match) {
            result.append(child)
            result.append(contentsOf: descendants(of: child))
        }
        return result
    }

    private static func childSuffix(_ name: String) -> String {
        isBareIdentifier(name) ? ".\(name)" : "['\(name)']"
    }

    /// The final key component of a path, for recursive-descent key matching.
    private static func childKey(_ path: String) -> String? {
        if let range = path.range(of: "['", options: .backwards),
           let end = path.range(of: "']", options: .backwards),
           range.upperBound <= end.lowerBound {
            return String(path[range.upperBound..<end.lowerBound])
        }
        if let range = path.range(of: ".", options: .backwards) {
            let candidate = String(path[range.upperBound...])
            return candidate.contains("[") ? nil : candidate
        }
        return nil
    }

    private static func isBareIdentifier(_ name: String) -> Bool {
        !name.isEmpty && name.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" }
    }

    // MARK: Parsing

    private static func parse(_ query: String) throws -> [Step] {
        let chars = Array(query)
        var index = 0
        guard chars.first == "$" else {
            throw EvaluationError.syntax("Query must start with '$'")
        }
        index += 1

        var steps: [Step] = []
        while index < chars.count {
            switch chars[index] {
            case ".":
                index += 1
                if index < chars.count, chars[index] == "." {
                    index += 1
                    if index < chars.count, chars[index] == "*" {
                        steps.append(.recursiveAll)
                        index += 1
                    } else {
                        steps.append(.recursiveChild(readIdentifier(chars, &index)))
                    }
                } else if index < chars.count, chars[index] == "*" {
                    steps.append(.allChildren)
                    index += 1
                } else {
                    let name = readIdentifier(chars, &index)
                    guard !name.isEmpty else { throw EvaluationError.syntax("Expected a key after '.'") }
                    steps.append(.child(name))
                }

            case "[":
                steps.append(try parseBracket(chars, &index))

            default:
                throw EvaluationError.syntax("Unexpected character '\(chars[index])'")
            }
        }
        return steps
    }

    private static func parseBracket(_ chars: [Character], _ index: inout Int) throws -> Step {
        index += 1 // consume '['
        guard index < chars.count else { throw EvaluationError.syntax("Unterminated '['") }

        let step: Step
        if chars[index] == "'" || chars[index] == "\"" {
            let quote = chars[index]
            index += 1
            var name = ""
            while index < chars.count, chars[index] != quote {
                name.append(chars[index])
                index += 1
            }
            guard index < chars.count else { throw EvaluationError.syntax("Unterminated quoted key") }
            index += 1 // consume closing quote
            step = .child(name)
        } else if chars[index] == "*" {
            index += 1
            step = .allChildren
        } else {
            var text = ""
            while index < chars.count, chars[index] != "]" {
                text.append(chars[index])
                index += 1
            }
            guard let value = Int(text.trimmingCharacters(in: .whitespaces)) else {
                throw EvaluationError.syntax("Expected an array index, got '\(text)'")
            }
            step = .index(value)
        }

        guard index < chars.count, chars[index] == "]" else {
            throw EvaluationError.syntax("Expected ']'")
        }
        index += 1 // consume ']'
        return step
    }

    private static func readIdentifier(_ chars: [Character], _ index: inout Int) -> String {
        var name = ""
        while index < chars.count {
            let char = chars[index]
            guard char.isLetter || char.isNumber || char == "_" || char == "-" else { break }
            name.append(char)
            index += 1
        }
        return name
    }
}
