import Foundation

/// A target language for model generation.
enum ModelLanguage: String, CaseIterable, Identifiable {
    case swift
    case kotlin
    case typescript
    case go
    case python
    case dart

    var id: String { rawValue }

    var title: String {
        switch self {
        case .swift: "Swift"
        case .kotlin: "Kotlin"
        case .typescript: "TypeScript"
        case .go: "Go"
        case .python: "Python"
        case .dart: "Dart"
        }
    }

    var fileExtension: String {
        switch self {
        case .swift: "swift"
        case .kotlin: "kt"
        case .typescript: "ts"
        case .go: "go"
        case .python: "py"
        case .dart: "dart"
        }
    }
}

/// Generates typed model declarations from a ``JSONValue``.
///
/// Infers a struct-per-object schema (merging the fields of arrays of objects,
/// marking sometimes-absent or null fields optional), promotes small sets of
/// repeated string values to enums, and renders idiomatic code — including
/// `fromJson`/`toJson` for Dart.
struct ModelCodeGenerator {
    let language: ModelLanguage
    let rootName: String

    func generate(from value: JSONValue) -> String {
        var builder = SchemaBuilder()
        _ = builder.reference(for: value, suggestedName: rootName.isEmpty ? "Root" : rootName)
        guard !builder.structs.isEmpty else {
            return "// Provide a JSON object, or an array of objects, to generate models."
        }
        return render(structs: builder.structs, enums: builder.enums)
    }

    // MARK: Rendering

    private func render(structs: [SchemaBuilder.StructDef], enums: [SchemaBuilder.EnumDef]) -> String {
        switch language {
        case .swift: renderSwift(structs, enums)
        case .kotlin: renderKotlin(structs, enums)
        case .typescript: renderTypeScript(structs, enums)
        case .go: renderGo(structs, enums)
        case .python: renderPython(structs, enums)
        case .dart: renderDart(structs) // Dart treats enums as String (see dartType)
        }
    }

    private func renderSwift(_ structs: [SchemaBuilder.StructDef], _ enums: [SchemaBuilder.EnumDef]) -> String {
        var blocks = enums.map { def -> String in
            var lines = ["enum \(def.name): String, Codable {"]
            for value in def.values {
                let name = Naming.camelCase(value)
                lines.append(name == value ? "    case \(name)" : "    case \(name) = \"\(value)\"")
            }
            lines.append("}")
            return lines.joined(separator: "\n")
        }
        blocks += structs.map { def in
            var lines = ["struct \(def.name): Codable {"]
            var codingKeys: [(String, String)] = []
            for field in def.fields {
                let name = Naming.camelCase(field.key)
                lines.append("    let \(name): \(swiftType(field.type))\(field.optional ? "?" : "")")
                if name != field.key { codingKeys.append((name, field.key)) }
            }
            if !codingKeys.isEmpty {
                lines.append("")
                lines.append("    enum CodingKeys: String, CodingKey {")
                for (name, key) in codingKeys {
                    lines.append("        case \(name) = \"\(key)\"")
                }
                lines.append("    }")
            }
            lines.append("}")
            return lines.joined(separator: "\n")
        }
        return blocks.joined(separator: "\n\n") + "\n"
    }

    private func renderKotlin(_ structs: [SchemaBuilder.StructDef], _ enums: [SchemaBuilder.EnumDef]) -> String {
        var blocks = enums.map { def -> String in
            let cases = def.values.map { value -> String in
                let name = Naming.camelCase(value)
                return name == value ? "    \(name)" : "    @SerialName(\"\(value)\") \(name)"
            }
            return "@Serializable\nenum class \(def.name) {\n\(cases.joined(separator: ",\n"))\n}"
        }
        blocks += structs.map { def in
            let fields = def.fields.map { field -> String in
                let name = Naming.camelCase(field.key)
                let annotation = name != field.key ? "@SerialName(\"\(field.key)\") " : ""
                return "    \(annotation)val \(name): \(kotlinType(field.type))\(field.optional ? "? = null" : "")"
            }
            return "@Serializable\ndata class \(def.name)(\n\(fields.joined(separator: ",\n"))\n)"
        }
        return "import kotlinx.serialization.Serializable\nimport kotlinx.serialization.SerialName\n\n"
            + blocks.joined(separator: "\n\n") + "\n"
    }

    private func renderTypeScript(_ structs: [SchemaBuilder.StructDef], _ enums: [SchemaBuilder.EnumDef]) -> String {
        var blocks = enums.map { def in
            "export type \(def.name) = \(def.values.map { "\"\($0)\"" }.joined(separator: " | "));"
        }
        blocks += structs.map { def in
            var lines = ["export interface \(def.name) {"]
            for field in def.fields {
                lines.append("  \(tsKey(field.key))\(field.optional ? "?" : ""): \(tsType(field.type));")
            }
            lines.append("}")
            return lines.joined(separator: "\n")
        }
        return blocks.joined(separator: "\n\n") + "\n"
    }

    private func renderGo(_ structs: [SchemaBuilder.StructDef], _ enums: [SchemaBuilder.EnumDef]) -> String {
        var blocks = enums.map { def -> String in
            var lines = ["type \(def.name) string", "", "const ("]
            for value in def.values {
                lines.append("\t\(def.name)\(Naming.pascalCase(value)) \(def.name) = \"\(value)\"")
            }
            lines.append(")")
            return lines.joined(separator: "\n")
        }
        blocks += structs.map { def in
            var lines = ["type \(def.name) struct {"]
            for field in def.fields {
                let omit = field.optional ? ",omitempty" : ""
                lines.append("\t\(Naming.pascalCase(field.key)) \(goType(field.type)) `json:\"\(field.key)\(omit)\"`")
            }
            lines.append("}")
            return lines.joined(separator: "\n")
        }
        return blocks.joined(separator: "\n\n") + "\n"
    }

    private func renderPython(_ structs: [SchemaBuilder.StructDef], _ enums: [SchemaBuilder.EnumDef]) -> String {
        var blocks = enums.map { def -> String in
            var lines = ["class \(def.name)(str, Enum):"]
            for value in def.values {
                lines.append("    \(Naming.upperSnake(value)) = \"\(value)\"")
            }
            return lines.joined(separator: "\n")
        }
        blocks += structs.map { def in
            var lines = ["@dataclass", "class \(def.name):"]
            for field in def.fields where !field.optional {
                lines.append("    \(Naming.snakeCase(field.key)): \(pythonType(field.type))")
            }
            for field in def.fields where field.optional {
                lines.append("    \(Naming.snakeCase(field.key)): Optional[\(pythonType(field.type))] = None")
            }
            if def.fields.isEmpty { lines.append("    pass") }
            return lines.joined(separator: "\n")
        }
        return "from dataclasses import dataclass\nfrom enum import Enum\nfrom typing import Any, List, Optional\n\n\n"
            + blocks.joined(separator: "\n\n\n") + "\n"
    }

    private func renderDart(_ structs: [SchemaBuilder.StructDef]) -> String {
        structs.map { def in
            var lines = ["class \(def.name) {"]
            for field in def.fields {
                lines.append("  final \(dartType(field.type))\(field.optional ? "?" : "") \(Naming.camelCase(field.key));")
            }
            let params = def.fields
                .map { "    \($0.optional ? "" : "required ")this.\(Naming.camelCase($0.key))," }
                .joined(separator: "\n")
            lines.append("")
            lines.append("  \(def.name)({\n\(params)\n  });")

            lines.append("")
            lines.append("  factory \(def.name).fromJson(Map<String, dynamic> json) => \(def.name)(")
            for field in def.fields {
                lines.append("    \(Naming.camelCase(field.key)): \(dartFromJson(field)),")
            }
            lines.append("  );")

            lines.append("")
            lines.append("  Map<String, dynamic> toJson() => {")
            for field in def.fields {
                lines.append("    '\(field.key)': \(dartToJson(field)),")
            }
            lines.append("  };")
            lines.append("}")
            return lines.joined(separator: "\n")
        }.joined(separator: "\n\n") + "\n"
    }

    // MARK: Dart JSON expressions

    private func dartFromJson(_ field: SchemaBuilder.Field) -> String {
        let access = "json['\(field.key)']"
        switch field.type {
        case let .named(name):
            let expr = "\(name).fromJson(\(access) as Map<String, dynamic>)"
            return field.optional ? "\(access) == null ? null : \(expr)" : expr
        case let .array(element):
            switch element {
            case let .named(name):
                let expr = "(\(access) as List).map((e) => \(name).fromJson(e as Map<String, dynamic>)).toList()"
                return field.optional ? "\(access) == null ? null : \(expr)" : expr
            default:
                let expr = "(\(access) as List).cast<\(dartType(element))>()"
                return field.optional ? "\(access) == null ? null : \(expr)" : expr
            }
        default:
            return "\(access) as \(dartType(field.type))\(field.optional ? "?" : "")"
        }
    }

    private func dartToJson(_ field: SchemaBuilder.Field) -> String {
        let name = Naming.camelCase(field.key)
        switch field.type {
        case .named:
            return field.optional ? "\(name)?.toJson()" : "\(name).toJson()"
        case let .array(element):
            if case .named = element {
                return field.optional
                    ? "\(name)?.map((e) => e.toJson()).toList()"
                    : "\(name).map((e) => e.toJson()).toList()"
            }
            return name
        default:
            return name
        }
    }

    // MARK: Type maps

    private func swiftType(_ ref: SchemaBuilder.TypeRef) -> String {
        switch ref {
        case .string: "String"
        case .int: "Int"
        case .double: "Double"
        case .bool: "Bool"
        case .any: "String"
        case let .named(name), let .enumeration(name): name
        case let .array(element): "[\(swiftType(element))]"
        }
    }

    private func kotlinType(_ ref: SchemaBuilder.TypeRef) -> String {
        switch ref {
        case .string: "String"
        case .int: "Int"
        case .double: "Double"
        case .bool: "Boolean"
        case .any: "String"
        case let .named(name), let .enumeration(name): name
        case let .array(element): "List<\(kotlinType(element))>"
        }
    }

    private func tsType(_ ref: SchemaBuilder.TypeRef) -> String {
        switch ref {
        case .string: "string"
        case .int, .double: "number"
        case .bool: "boolean"
        case .any: "any"
        case let .named(name), let .enumeration(name): name
        case let .array(element): "\(tsType(element))[]"
        }
    }

    private func goType(_ ref: SchemaBuilder.TypeRef) -> String {
        switch ref {
        case .string: "string"
        case .int: "int"
        case .double: "float64"
        case .bool: "bool"
        case .any: "interface{}"
        case let .named(name), let .enumeration(name): name
        case let .array(element): "[]\(goType(element))"
        }
    }

    private func pythonType(_ ref: SchemaBuilder.TypeRef) -> String {
        switch ref {
        case .string: "str"
        case .int: "int"
        case .double: "float"
        case .bool: "bool"
        case .any: "Any"
        case let .named(name), let .enumeration(name): name
        case let .array(element): "List[\(pythonType(element))]"
        }
    }

    private func dartType(_ ref: SchemaBuilder.TypeRef) -> String {
        switch ref {
        case .string: "String"
        case .int: "int"
        case .double: "double"
        case .bool: "bool"
        case .any: "dynamic"
        case .enumeration: "String" // Dart renders enum-typed fields as String
        case let .named(name): name
        case let .array(element): "List<\(dartType(element))>"
        }
    }

    private func tsKey(_ key: String) -> String {
        let isIdentifier = !key.isEmpty
            && key.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "$" }
            && !(key.first?.isNumber ?? false)
        return isIdentifier ? key : "\"\(key)\""
    }
}

// MARK: - Schema inference

private struct SchemaBuilder {
    indirect enum TypeRef {
        case string, int, double, bool, any
        case named(String)
        case enumeration(String)
        case array(TypeRef)
    }

    struct Field {
        let key: String
        let type: TypeRef
        let optional: Bool
    }

    struct StructDef {
        let name: String
        let fields: [Field]
    }

    struct EnumDef {
        let name: String
        let values: [String]
    }

    private(set) var structs: [StructDef] = []
    private(set) var enums: [EnumDef] = []
    private var usedNames: Set<String> = []

    mutating func reference(for value: JSONValue, suggestedName: String) -> TypeRef {
        switch value {
        case .string: return .string
        case let .number(lexeme): return Self.isInteger(lexeme) ? .int : .double
        case .bool: return .bool
        case .null: return .any
        case let .object(members):
            return objectReference(members: members, suggestedName: suggestedName, optionalKeys: [], enumKeys: [:])
        case let .array(elements):
            guard let first = elements.first else { return .array(.any) }
            let objectMembers = elements.compactMap { element -> [JSONMember]? in
                if case let .object(members) = element { return members }
                return nil
            }
            if objectMembers.count == elements.count {
                let merged = Self.merge(objectMembers)
                return .array(objectReference(
                    members: merged.members,
                    suggestedName: Naming.singular(suggestedName),
                    optionalKeys: merged.optionalKeys,
                    enumKeys: merged.enumKeys
                ))
            }
            let stringValues = elements.compactMap { element -> String? in
                if case let .string(value) = element { return value }
                return nil
            }
            if stringValues.count == elements.count, let cases = Self.enumCases(stringValues) {
                return .array(makeEnum(suggestedName: Naming.singular(suggestedName), values: cases))
            }
            return .array(reference(for: first, suggestedName: Naming.singular(suggestedName)))
        }
    }

    private mutating func objectReference(
        members: [JSONMember],
        suggestedName: String,
        optionalKeys: Set<String>,
        enumKeys: [String: [String]]
    ) -> TypeRef {
        let name = uniqueName(Naming.pascalCase(Naming.singular(suggestedName)))
        var fields: [Field] = []
        for member in members {
            let isNull = if case .null = member.value { true } else { false }
            let type: TypeRef = if case .string = member.value, let cases = enumKeys[member.key] {
                makeEnum(suggestedName: member.key, values: cases)
            } else {
                reference(for: member.value, suggestedName: member.key)
            }
            fields.append(Field(key: member.key, type: type, optional: isNull || optionalKeys.contains(member.key)))
        }
        structs.append(StructDef(name: name, fields: fields))
        return .named(name)
    }

    private mutating func makeEnum(suggestedName: String, values: [String]) -> TypeRef {
        let name = uniqueName(Naming.pascalCase(suggestedName))
        enums.append(EnumDef(name: name, values: values))
        return .enumeration(name)
    }

    private mutating func uniqueName(_ base: String) -> String {
        let start = base.isEmpty ? "Model" : base
        var candidate = start
        var counter = 2
        while usedNames.contains(candidate) {
            candidate = "\(start)\(counter)"
            counter += 1
        }
        usedNames.insert(candidate)
        return candidate
    }

    /// Merges array-of-object members, tracking optional and enum-candidate keys.
    private static func merge(
        _ objects: [[JSONMember]]
    ) -> (members: [JSONMember], optionalKeys: Set<String>, enumKeys: [String: [String]]) {
        var order: [String] = []
        var representative: [String: JSONValue] = [:]
        var presentCount: [String: Int] = [:]
        var nullKeys: Set<String> = []
        var stringValues: [String: [String]] = [:]

        for members in objects {
            for member in members {
                if representative[member.key] == nil {
                    order.append(member.key)
                    representative[member.key] = member.value
                } else if case .null = representative[member.key]! {
                    if case .null = member.value {} else { representative[member.key] = member.value }
                }
                presentCount[member.key, default: 0] += 1
                if case .null = member.value { nullKeys.insert(member.key) }
                if case let .string(value) = member.value { stringValues[member.key, default: []].append(value) }
            }
        }

        let total = objects.count
        var optionalKeys = nullKeys
        for key in order where (presentCount[key] ?? 0) < total {
            optionalKeys.insert(key)
        }

        var enumKeys: [String: [String]] = [:]
        for (key, values) in stringValues where values.count == presentCount[key] {
            if let cases = enumCases(values) { enumKeys[key] = cases }
        }

        let merged = order.map { JSONMember(key: $0, value: representative[$0] ?? .null) }
        return (merged, optionalKeys, enumKeys)
    }

    /// Returns the distinct values (first-seen order) when a set of strings looks
    /// like an enumeration, else `nil`.
    private static func enumCases(_ values: [String]) -> [String]? {
        guard values.count >= 3 else { return nil }
        var seen = Set<String>()
        var distinct: [String] = []
        for value in values where seen.insert(value).inserted {
            distinct.append(value)
        }
        guard distinct.count >= 2, distinct.count <= 8 else { return nil }
        guard distinct.allSatisfy({ (1 ... 40).contains($0.count) && !$0.contains("\n") }) else { return nil }
        return distinct
    }

    private static func isInteger(_ lexeme: String) -> Bool {
        !lexeme.contains(".") && !lexeme.lowercased().contains("e") && Int(lexeme) != nil
    }
}

// MARK: - Naming

private enum Naming {
    static func pascalCase(_ raw: String) -> String {
        let parts = raw.split { !$0.isLetter && !$0.isNumber }
        let joined = parts.map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
        let cleaned = joined.isEmpty ? "Field" : joined
        return (cleaned.first?.isNumber ?? false) ? "_" + cleaned : cleaned
    }

    static func camelCase(_ raw: String) -> String {
        let pascal = pascalCase(raw)
        return pascal.prefix(1).lowercased() + pascal.dropFirst()
    }

    static func snakeCase(_ raw: String) -> String {
        var result = ""
        for (offset, character) in raw.enumerated() {
            if character.isUppercase {
                if offset > 0 { result.append("_") }
                result.append(Character(character.lowercased()))
            } else if character.isLetter || character.isNumber {
                result.append(character)
            } else {
                result.append("_")
            }
        }
        return result.isEmpty ? "field" : result
    }

    static func upperSnake(_ raw: String) -> String {
        snakeCase(raw).uppercased()
    }

    static func singular(_ raw: String) -> String {
        if raw.count > 3, raw.hasSuffix("ies") { return String(raw.dropLast(3)) + "y" }
        if raw.count > 2, raw.hasSuffix("ses") { return String(raw.dropLast(2)) }
        if raw.count > 1, raw.hasSuffix("s"), !raw.hasSuffix("ss") { return String(raw.dropLast()) }
        return raw
    }
}
