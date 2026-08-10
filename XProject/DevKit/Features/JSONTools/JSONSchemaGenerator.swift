import Foundation

/// Infers a JSON Schema (draft-07) from a sample JSON document.
///
/// Objects become `type: object` with `properties` and a `required` list; arrays
/// become `type: array` with an `items` schema. Arrays of objects are merged so
/// `items` covers every observed field, with `required` limited to fields present
/// (and non-null) in every element.
enum JSONSchemaGenerator {
    static func generate(from value: JSONValue) -> String {
        var schema = schema(for: value)
        if case var .object(members) = schema {
            members.insert(
                JSONMember(key: "$schema", value: .string("http://json-schema.org/draft-07/schema#")),
                at: 0
            )
            schema = .object(members)
        }
        return JSONWriter.string(from: schema, options: .pretty)
    }

    private static func schema(for value: JSONValue) -> JSONValue {
        switch value {
        case .string: typeSchema("string")
        case let .number(lexeme): typeSchema(isInteger(lexeme) ? "integer" : "number")
        case .bool: typeSchema("boolean")
        case .null: typeSchema("null")
        case let .object(members): objectSchema(members)
        case let .array(elements): arraySchema(elements)
        }
    }

    private static func objectSchema(_ members: [JSONMember]) -> JSONValue {
        var properties: [JSONMember] = []
        var required: [JSONValue] = []
        for member in members {
            properties.append(JSONMember(key: member.key, value: schema(for: member.value)))
            if !isNull(member.value) { required.append(.string(member.key)) }
        }
        return assemble(type: "object", properties: properties, required: required)
    }

    private static func arraySchema(_ elements: [JSONValue]) -> JSONValue {
        let items = itemsSchema(elements)
        return .object([
            JSONMember(key: "type", value: .string("array")),
            JSONMember(key: "items", value: items),
        ])
    }

    private static func itemsSchema(_ elements: [JSONValue]) -> JSONValue {
        guard let first = elements.first else { return .object([]) }
        let objects = elements.compactMap { element -> [JSONMember]? in
            if case let .object(members) = element { return members }
            return nil
        }
        if objects.count == elements.count { return mergedObjectSchema(objects) }
        return schema(for: first)
    }

    private static func mergedObjectSchema(_ objects: [[JSONMember]]) -> JSONValue {
        var order: [String] = []
        var representative: [String: JSONValue] = [:]
        var presentCount: [String: Int] = [:]
        var nullKeys: Set<String> = []

        for members in objects {
            for member in members {
                if representative[member.key] == nil {
                    order.append(member.key)
                    representative[member.key] = member.value
                } else if isNull(representative[member.key]!), !isNull(member.value) {
                    representative[member.key] = member.value
                }
                presentCount[member.key, default: 0] += 1
                if isNull(member.value) { nullKeys.insert(member.key) }
            }
        }

        var properties: [JSONMember] = []
        var required: [JSONValue] = []
        for key in order {
            properties.append(JSONMember(key: key, value: schema(for: representative[key] ?? .null)))
            if presentCount[key] == objects.count, !nullKeys.contains(key) {
                required.append(.string(key))
            }
        }
        return assemble(type: "object", properties: properties, required: required)
    }

    // MARK: Helpers

    private static func assemble(type: String, properties: [JSONMember], required: [JSONValue]) -> JSONValue {
        var members = [
            JSONMember(key: "type", value: .string(type)),
            JSONMember(key: "properties", value: .object(properties)),
        ]
        if !required.isEmpty {
            members.append(JSONMember(key: "required", value: .array(required)))
        }
        return .object(members)
    }

    private static func typeSchema(_ type: String) -> JSONValue {
        .object([JSONMember(key: "type", value: .string(type))])
    }

    private static func isNull(_ value: JSONValue) -> Bool {
        if case .null = value { return true }
        return false
    }

    private static func isInteger(_ lexeme: String) -> Bool {
        !lexeme.contains(".") && !lexeme.lowercased().contains("e") && Int(lexeme) != nil
    }
}
