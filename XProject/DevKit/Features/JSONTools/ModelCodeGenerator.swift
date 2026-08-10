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
/// marking sometimes-absent or null fields optional) and renders it as idiomatic
/// code for the chosen language.
struct ModelCodeGenerator {
    let language: ModelLanguage
    let rootName: String

    func generate(from value: JSONValue) -> String {
        var builder = SchemaBuilder()
        _ = builder.reference(for: value, suggestedName: rootName.isEmpty ? "Root" : rootName)
        guard !builder.structs.isEmpty else {
            return "// Provide a JSON object, or an array of objects, to generate models."
        }
        return render(builder.structs)
    }

    // MARK: Rendering

    private func render(_ structs: [SchemaBuilder.StructDef]) -> String {
        switch language {
        case .swift: renderSwift(structs)
        case .kotlin: renderKotlin(structs)
        case .typescript: renderTypeScript(structs)
        case .go: renderGo(structs)
        case .python: renderPython(structs)
        case .dart: renderDart(structs)
        }
    }

    private func renderSwift(_ structs: [SchemaBuilder.StructDef]) -> String {
        structs.map { def in
            var lines = ["struct \(def.name): Codable {"]
            var codingKeys: [(String, String)] = []
            for field in def.fields {
                let name = Naming.camelCase(field.key)
                let type = swiftType(field.type) + (field.optional ? "?" : "")
                lines.append("    let \(name): \(type)")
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
        }.joined(separator: "\n\n") + "\n"
    }

    private func renderKotlin(_ structs: [SchemaBuilder.StructDef]) -> String {
        let body = structs.map { def in
            var lines = ["@Serializable", "data class \(def.name)("]
            let fields = def.fields.map { field -> String in
                let name = Naming.camelCase(field.key)
                let type = kotlinType(field.type) + (field.optional ? "? = null" : "")
                let annotation = name != field.key ? "@SerialName(\"\(field.key)\") " : ""
                return "    \(annotation)val \(name): \(type)"
            }
            lines.append(fields.joined(separator: ",\n"))
            lines.append(")")
            return lines.joined(separator: "\n")
        }.joined(separator: "\n\n")
        return "import kotlinx.serialization.Serializable\nimport kotlinx.serialization.SerialName\n\n" + body + "\n"
    }

    private func renderTypeScript(_ structs: [SchemaBuilder.StructDef]) -> String {
        structs.map { def in
            var lines = ["export interface \(def.name) {"]
            for field in def.fields {
                let optional = field.optional ? "?" : ""
                lines.append("  \(tsKey(field.key))\(optional): \(tsType(field.type));")
            }
            lines.append("}")
            return lines.joined(separator: "\n")
        }.joined(separator: "\n\n") + "\n"
    }

    private func renderGo(_ structs: [SchemaBuilder.StructDef]) -> String {
        structs.map { def in
            var lines = ["type \(def.name) struct {"]
            for field in def.fields {
                let name = Naming.pascalCase(field.key)
                let omit = field.optional ? ",omitempty" : ""
                lines.append("\t\(name) \(goType(field.type)) `json:\"\(field.key)\(omit)\"`")
            }
            lines.append("}")
            return lines.joined(separator: "\n")
        }.joined(separator: "\n\n") + "\n"
    }

    private func renderPython(_ structs: [SchemaBuilder.StructDef]) -> String {
        let body = structs.map { def in
            var lines = ["@dataclass", "class \(def.name):"]
            let required = def.fields.filter { !$0.optional }
            let optional = def.fields.filter(\.optional)
            for field in required {
                lines.append("    \(Naming.snakeCase(field.key)): \(pythonType(field.type))")
            }
            for field in optional {
                lines.append("    \(Naming.snakeCase(field.key)): Optional[\(pythonType(field.type))] = None")
            }
            if def.fields.isEmpty { lines.append("    pass") }
            return lines.joined(separator: "\n")
        }.joined(separator: "\n\n\n")
        return "from dataclasses import dataclass\nfrom typing import Any, List, Optional\n\n\n" + body + "\n"
    }

    private func renderDart(_ structs: [SchemaBuilder.StructDef]) -> String {
        structs.map { def in
            var lines = ["class \(def.name) {"]
            for field in def.fields {
                let type = dartType(field.type) + (field.optional ? "?" : "")
                lines.append("  final \(type) \(Naming.camelCase(field.key));")
            }
            let params = def.fields.map { "    \($0.optional ? "" : "required ")this.\(Naming.camelCase($0.key)),  " }.joined(separator: "\n")
            lines.append("")
            lines.append("  \(def.name)({\n\(params)\n  });")
            lines.append("}")
            return lines.joined(separator: "\n")
        }.joined(separator: "\n\n") + "\n"
    }

    // MARK: Type maps

    private func swiftType(_ ref: SchemaBuilder.TypeRef) -> String {
        switch ref {
        case .string: "String"
        case .int: "Int"
        case .double: "Double"
        case .bool: "Bool"
        case .any: "String"
        case let .named(name): name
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
        case let .named(name): name
        case let .array(element): "List<\(kotlinType(element))>"
        }
    }

    private func tsType(_ ref: SchemaBuilder.TypeRef) -> String {
        switch ref {
        case .string: "string"
        case .int, .double: "number"
        case .bool: "boolean"
        case .any: "any"
        case let .named(name): name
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
        case let .named(name): name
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
        case let .named(name): name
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
        case let .named(name): name
        case let .array(element): "List<\(dartType(element))>"
        }
    }

    private func tsKey(_ key: String) -> String {
        let isIdentifier = !key.isEmpty && key.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "$" }
            && !(key.first?.isNumber ?? false)
        return isIdentifier ? key : "\"\(key)\""
    }
}

// MARK: - Schema inference

private struct SchemaBuilder {
    indirect enum TypeRef {
        case string, int, double, bool, any
        case named(String)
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

    private(set) var structs: [StructDef] = []
    private var usedNames: Set<String> = []

    mutating func reference(for value: JSONValue, suggestedName: String) -> TypeRef {
        switch value {
        case .string: return .string
        case let .number(lexeme): return Self.isInteger(lexeme) ? .int : .double
        case .bool: return .bool
        case .null: return .any
        case let .object(members):
            return objectReference(members: members, suggestedName: suggestedName, optionalKeys: [])
        case let .array(elements):
            guard let first = elements.first else { return .array(.any) }
            let objectMembers = elements.compactMap { element -> [JSONMember]? in
                if case let .object(members) = element { return members }
                return nil
            }
            if objectMembers.count == elements.count {
                let (merged, optionalKeys) = Self.merge(objectMembers)
                return .array(objectReference(members: merged, suggestedName: Naming.singular(suggestedName), optionalKeys: optionalKeys))
            }
            return .array(reference(for: first, suggestedName: Naming.singular(suggestedName)))
        }
    }

    private mutating func objectReference(members: [JSONMember], suggestedName: String, optionalKeys: Set<String>) -> TypeRef {
        let name = uniqueName(Naming.pascalCase(Naming.singular(suggestedName)))
        var fields: [Field] = []
        for member in members {
            let ref = reference(for: member.value, suggestedName: member.key)
            let isNull = if case .null = member.value { true } else { false }
            fields.append(Field(key: member.key, type: ref, optional: isNull || optionalKeys.contains(member.key)))
        }
        structs.append(StructDef(name: name, fields: fields))
        return .named(name)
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

    /// Merges the members of several objects into one, preferring the first
    /// non-null value per key and marking keys that are missing or null optional.
    private static func merge(_ objects: [[JSONMember]]) -> (members: [JSONMember], optionalKeys: Set<String>) {
        var order: [String] = []
        var representative: [String: JSONValue] = [:]
        var presentCount: [String: Int] = [:]
        var nullKeys: Set<String> = []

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
            }
        }

        let total = objects.count
        var optionalKeys = nullKeys
        for key in order where (presentCount[key] ?? 0) < total {
            optionalKeys.insert(key)
        }
        let merged = order.map { JSONMember(key: $0, value: representative[$0] ?? .null) }
        return (merged, optionalKeys)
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

    static func singular(_ raw: String) -> String {
        if raw.count > 3, raw.hasSuffix("ies") { return String(raw.dropLast(3)) + "y" }
        if raw.count > 2, raw.hasSuffix("ses") { return String(raw.dropLast(2)) }
        if raw.count > 1, raw.hasSuffix("s"), !raw.hasSuffix("ss") { return String(raw.dropLast()) }
        return raw
    }
}
