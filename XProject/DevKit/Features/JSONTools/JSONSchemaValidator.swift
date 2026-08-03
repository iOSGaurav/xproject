import Foundation

/// A single schema violation, located by the path of the offending value.
struct ValidationIssue: Equatable, Identifiable {
    let id = UUID()
    var path: String
    var message: String

    static func == (lhs: ValidationIssue, rhs: ValidationIssue) -> Bool {
        lhs.path == rhs.path && lhs.message == rhs.message
    }
}

/// Validates a ``JSONValue`` against a pragmatic subset of JSON Schema.
///
/// Supported keywords: `type`, `required`, `properties`, `items`, `enum`,
/// `minimum`, `maximum`, `minLength`, `maxLength`, `pattern`. Unsupported
/// keywords are ignored rather than treated as errors.
enum JSONSchemaValidator {
    static func validate(_ value: JSONValue, against schema: JSONValue) -> [ValidationIssue] {
        var issues: [ValidationIssue] = []
        validate(value, against: schema, path: "$", into: &issues)
        return issues
    }

    private static func validate(
        _ value: JSONValue,
        against schema: JSONValue,
        path: String,
        into issues: inout [ValidationIssue]
    ) {
        guard case .object = schema else { return }

        validateType(value, schema: schema, path: path, into: &issues)
        validateEnum(value, schema: schema, path: path, into: &issues)
        validateNumericBounds(value, schema: schema, path: path, into: &issues)
        validateStringConstraints(value, schema: schema, path: path, into: &issues)
        validateObject(value, schema: schema, path: path, into: &issues)
        validateArray(value, schema: schema, path: path, into: &issues)
    }

    // MARK: type

    private static func validateType(
        _ value: JSONValue,
        schema: JSONValue,
        path: String,
        into issues: inout [ValidationIssue]
    ) {
        let expected: [String]
        switch schema["type"] {
        case let .string(name): expected = [name]
        case let .array(names): expected = names.compactMap { if case let .string(s) = $0 { return s } else { return nil } }
        default: return
        }
        guard !expected.isEmpty else { return }
        guard expected.contains(where: { matches(type: $0, value: value) }) else {
            let list = expected.joined(separator: " or ")
            issues.append(ValidationIssue(
                path: path,
                message: "Expected type \(list) but found \(value.typeName.lowercased())"
            ))
            return
        }
    }

    private static func matches(type name: String, value: JSONValue) -> Bool {
        switch name {
        case "object": if case .object = value { return true }
        case "array": if case .array = value { return true }
        case "string": if case .string = value { return true }
        case "boolean": if case .bool = value { return true }
        case "null": if case .null = value { return true }
        case "number": if case .number = value { return true }
        case "integer":
            if let double = value.doubleValue { return double.rounded() == double }
        default:
            return false
        }
        return false
    }

    // MARK: enum

    private static func validateEnum(
        _ value: JSONValue,
        schema: JSONValue,
        path: String,
        into issues: inout [ValidationIssue]
    ) {
        guard case let .array(allowed) = schema["enum"] else { return }
        let isAllowed = allowed.contains { candidate in
            candidate == value ||
            (candidate.doubleValue != nil && candidate.doubleValue == value.doubleValue)
        }
        if !isAllowed {
            issues.append(ValidationIssue(
                path: path,
                message: "Value is not one of the allowed options"
            ))
        }
    }

    // MARK: numbers

    private static func validateNumericBounds(
        _ value: JSONValue,
        schema: JSONValue,
        path: String,
        into issues: inout [ValidationIssue]
    ) {
        guard let number = value.doubleValue else { return }
        if let minimum = schema["minimum"]?.doubleValue, number < minimum {
            issues.append(ValidationIssue(path: path, message: "Value \(number) is below minimum \(minimum)"))
        }
        if let maximum = schema["maximum"]?.doubleValue, number > maximum {
            issues.append(ValidationIssue(path: path, message: "Value \(number) is above maximum \(maximum)"))
        }
    }

    // MARK: strings

    private static func validateStringConstraints(
        _ value: JSONValue,
        schema: JSONValue,
        path: String,
        into issues: inout [ValidationIssue]
    ) {
        guard case let .string(string) = value else { return }
        let length = string.count
        if case let .number(lexeme) = schema["minLength"], let minimum = Int(lexeme), length < minimum {
            issues.append(ValidationIssue(path: path, message: "Length \(length) is below minLength \(minimum)"))
        }
        if case let .number(lexeme) = schema["maxLength"], let maximum = Int(lexeme), length > maximum {
            issues.append(ValidationIssue(path: path, message: "Length \(length) exceeds maxLength \(maximum)"))
        }
        if case let .string(pattern) = schema["pattern"] {
            if let regex = try? NSRegularExpression(pattern: pattern) {
                let range = NSRange(string.startIndex..., in: string)
                if regex.firstMatch(in: string, range: range) == nil {
                    issues.append(ValidationIssue(path: path, message: "Value does not match pattern /\(pattern)/"))
                }
            } else {
                issues.append(ValidationIssue(path: path, message: "Schema has an invalid pattern /\(pattern)/"))
            }
        }
    }

    // MARK: object

    private static func validateObject(
        _ value: JSONValue,
        schema: JSONValue,
        path: String,
        into issues: inout [ValidationIssue]
    ) {
        guard case let .object(members) = value else { return }

        if case let .array(required) = schema["required"] {
            for case let .string(key) in required where value[key] == nil {
                issues.append(ValidationIssue(path: path, message: "Missing required property '\(key)'"))
            }
        }

        guard case let .object(propertySchemas) = schema["properties"] else { return }
        for member in members {
            guard let propertySchema = propertySchemas.first(where: { $0.key == member.key })?.value else {
                continue
            }
            validate(member.value, against: propertySchema, path: "\(path).\(member.key)", into: &issues)
        }
    }

    // MARK: array

    private static func validateArray(
        _ value: JSONValue,
        schema: JSONValue,
        path: String,
        into issues: inout [ValidationIssue]
    ) {
        guard case let .array(elements) = value, let itemSchema = schema["items"] else { return }
        for (offset, element) in elements.enumerated() {
            validate(element, against: itemSchema, path: "\(path)[\(offset)]", into: &issues)
        }
    }
}
