import Foundation

/// A single developer utility offered in the Utilities feature.
enum UtilityTool: String, CaseIterable, Identifiable, Hashable {
    case uuid
    case password
    case qrcode
    case base64
    case hash
    case jwt
    case timestamp
    case color
    case regex
    case markdown

    var id: String { rawValue }

    var title: String {
        switch self {
        case .uuid: "UUID Generator"
        case .password: "Password Generator"
        case .qrcode: "QR Code"
        case .base64: "Base64"
        case .hash: "Hash"
        case .jwt: "JWT Decoder"
        case .timestamp: "Timestamp"
        case .color: "Color"
        case .regex: "Regex Tester"
        case .markdown: "Markdown"
        }
    }

    var systemImage: String {
        switch self {
        case .uuid: "number"
        case .password: "key.horizontal"
        case .qrcode: "qrcode"
        case .base64: "arrow.left.arrow.right"
        case .hash: "number.square"
        case .jwt: "checkmark.shield"
        case .timestamp: "clock"
        case .color: "paintpalette"
        case .regex: "textformat.abc"
        case .markdown: "doc.richtext"
        }
    }

    var category: Category {
        switch self {
        case .uuid, .password, .qrcode: .generators
        case .base64, .hash, .jwt: .encoding
        case .timestamp, .color: .converters
        case .regex, .markdown: .text
        }
    }

    /// Sidebar grouping for the tool list.
    enum Category: String, CaseIterable, Identifiable {
        case generators
        case encoding
        case converters
        case text

        var id: String { rawValue }

        var title: String {
            switch self {
            case .generators: "Generators"
            case .encoding: "Encoding"
            case .converters: "Converters"
            case .text: "Text"
            }
        }
    }
}
