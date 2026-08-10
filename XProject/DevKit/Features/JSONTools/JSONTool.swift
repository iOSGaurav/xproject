import Foundation

/// A single tool offered in the JSON feature.
enum JSONTool: String, CaseIterable, Identifiable, Hashable {
    case viewer
    case editor
    case formatter
    case path
    case schema
    case diff
    case convert
    case model

    var id: String { rawValue }

    var title: String {
        switch self {
        case .viewer: "Viewer"
        case .editor: "Editor"
        case .formatter: "Formatter"
        case .path: "JSONPath"
        case .schema: "Schema Validation"
        case .diff: "Diff"
        case .convert: "Convert"
        case .model: "Models"
        }
    }

    var systemImage: String {
        switch self {
        case .viewer: "list.bullet.rectangle"
        case .editor: "square.and.pencil"
        case .formatter: "wand.and.stars"
        case .path: "magnifyingglass"
        case .schema: "checkmark.seal"
        case .diff: "arrow.left.arrow.right"
        case .convert: "arrow.2.squarepath"
        case .model: "curlybraces.square"
        }
    }

    var subtitle: String {
        switch self {
        case .viewer: "Explore JSON as a collapsible tree."
        case .editor: "Edit with live validation."
        case .formatter: "Pretty-print, minify, and sort keys."
        case .path: "Query with a JSONPath expression."
        case .schema: "Validate against a JSON Schema."
        case .diff: "Compare two JSON documents."
        case .convert: "Translate to and from YAML, XML, and CSV."
        case .model: "Generate typed models in Swift, Kotlin, TypeScript, and more."
        }
    }

    var category: Category {
        switch self {
        case .viewer, .editor: .inspect
        case .formatter, .convert, .model: .transform
        case .path, .schema, .diff: .analyze
        }
    }

    /// Sidebar grouping for the tool list.
    enum Category: String, CaseIterable, Identifiable {
        case inspect
        case transform
        case analyze

        var id: String { rawValue }

        var title: String {
            switch self {
            case .inspect: "Inspect"
            case .transform: "Transform"
            case .analyze: "Analyze"
            }
        }
    }
}
