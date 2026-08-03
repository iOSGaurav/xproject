import Foundation

/// Converts between ``JSONValue`` and a pragmatic XML representation.
///
/// Encoding wraps the document in a `<root>` element; object keys become child
/// elements, arrays become repeated elements, keys prefixed `@` become
/// attributes, and a `#text` key becomes element text. Decoding (via Foundation's
/// `XMLParser`) reverses this: repeated tags collapse into arrays, attributes
/// become `@name` keys, and text becomes `#text`. XML is untyped, so imported
/// scalars are strings.
enum XMLConverter {
    // MARK: Encoding

    static func encode(_ value: JSONValue) -> String {
        var output = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        output += element(named: "root", value: value, indent: 0)
        return output
    }

    private static func element(named name: String, value: JSONValue, indent: Int) -> String {
        let pad = String(repeating: "  ", count: indent)
        switch value {
        case let .array(elements):
            return elements
                .map { element(named: name, value: $0, indent: indent) }
                .joined(separator: "\n")

        case let .object(members):
            let attributes = members.filter { $0.key.hasPrefix("@") }
            let text = members.first { $0.key == "#text" }
            let children = members.filter { !$0.key.hasPrefix("@") && $0.key != "#text" }

            let attributeString = attributes.map {
                " \($0.key.dropFirst())=\"\(escapeAttribute(scalarText($0.value)))\""
            }.joined()

            if children.isEmpty {
                if let text {
                    return "\(pad)<\(name)\(attributeString)>\(escapeText(scalarText(text.value)))</\(name)>"
                }
                return "\(pad)<\(name)\(attributeString)/>"
            }

            let inner = children
                .map { element(named: $0.key, value: $0.value, indent: indent + 1) }
                .joined(separator: "\n")
            return "\(pad)<\(name)\(attributeString)>\n\(inner)\n\(pad)</\(name)>"

        case .null:
            return "\(pad)<\(name)/>"

        default:
            return "\(pad)<\(name)>\(escapeText(scalarText(value)))</\(name)>"
        }
    }

    private static func scalarText(_ value: JSONValue) -> String {
        switch value {
        case let .string(string): string
        case let .number(lexeme): lexeme
        case let .bool(bool): bool ? "true" : "false"
        default: ""
        }
    }

    private static func escapeText(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    private static func escapeAttribute(_ text: String) -> String {
        escapeText(text).replacingOccurrences(of: "\"", with: "&quot;")
    }

    // MARK: Decoding

    static func decode(_ text: String) throws -> JSONValue {
        let builder = TreeBuilder()
        let parser = XMLParser(data: Data(text.utf8))
        parser.delegate = builder
        guard parser.parse(), let root = builder.root else {
            let reason = parser.parserError?.localizedDescription ?? "Malformed XML"
            throw ConversionError(reason)
        }
        return value(from: root)
    }

    private static func value(from node: Element) -> JSONValue {
        let trimmedText = node.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if node.attributes.isEmpty && node.children.isEmpty {
            return trimmedText.isEmpty ? .null : .string(trimmedText)
        }

        var members: [JSONMember] = node.attributes.map {
            JSONMember(key: "@\($0.name)", value: .string($0.value))
        }
        for child in node.children {
            let childValue = value(from: child)
            if let index = members.firstIndex(where: { $0.key == child.name }) {
                if case let .array(existing) = members[index].value {
                    members[index].value = .array(existing + [childValue])
                } else {
                    members[index].value = .array([members[index].value, childValue])
                }
            } else {
                members.append(JSONMember(key: child.name, value: childValue))
            }
        }
        if !trimmedText.isEmpty {
            members.append(JSONMember(key: "#text", value: .string(trimmedText)))
        }
        return .object(members)
    }

    // MARK: Parse tree

    private final class Element {
        let name: String
        let attributes: [(name: String, value: String)]
        var children: [Element] = []
        var text = ""

        init(name: String, attributes: [String: String]) {
            self.name = name
            self.attributes = attributes.map { ($0.key, $0.value) }
        }
    }

    private final class TreeBuilder: NSObject, XMLParserDelegate {
        private(set) var root: Element?
        private var stack: [Element] = []

        func parser(
            _ parser: XMLParser,
            didStartElement elementName: String,
            namespaceURI: String?,
            qualifiedName: String?,
            attributes: [String: String]
        ) {
            let element = Element(name: elementName, attributes: attributes)
            stack.last?.children.append(element)
            stack.append(element)
            if root == nil { root = element }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            stack.last?.text += string
        }

        func parser(
            _ parser: XMLParser,
            didEndElement elementName: String,
            namespaceURI: String?,
            qualifiedName: String?
        ) {
            stack.removeLast()
        }
    }
}
