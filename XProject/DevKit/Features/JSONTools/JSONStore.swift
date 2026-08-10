import Foundation
import Observation

/// Holds the JSON feature's state. Each tool keeps its own independent input, so
/// switching tools never clobbers another's work. The scene shares one store
/// with both the content and the inspector so the inspector can reflect live
/// results without the tools sharing a document.
@Observable
final class JSONStore {
    /// Optional so the sidebar `List(selection:)` can bind by tag.
    var selection: JSONTool? = .viewer

    /// The effective tool, defaulting to the viewer when nothing is selected.
    var activeTool: JSONTool { selection ?? .viewer }

    // Inspect
    var viewerText = JSONSample.person
    /// The tree path the user last selected in the Viewer, shared so the
    /// inspector can describe that node.
    var viewerSelectedPath: String?
    var editorText = JSONSample.person

    // Transform
    var formatterText = JSONSample.person
    var formatterIndent = 2
    var formatterSortKeys = false
    var formatterMinify = false

    var convertText = JSONSample.person
    var convertFormat: ConversionFormat = .yaml
    var convertDirection: ConversionDirection = .fromJSON

    // Analyze
    var pathSubjectText = JSONSample.store
    var pathQuery = "$..title"

    var schemaSubjectText = JSONSample.person
    var schemaText = JSONSample.personSchema

    var diffLeftText = JSONSample.diffLeft
    var diffRightText = JSONSample.diffRight

    var modelSubjectText = JSONSample.person
    var modelRootName = "Root"
    var modelLanguage: ModelLanguage = .swift
}

// MARK: - Shared parse helper

extension JSONStore {
    /// Parses text, surfacing either the value or a positioned error. Used by
    /// tools and the inspector alike.
    enum ParseResult: Equatable {
        case empty
        case success(JSONValue)
        case failure(JSONParseError)
    }

    static func parse(_ text: String) -> ParseResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .empty }
        do {
            return try .success(JSONParser.parse(text))
        } catch let error as JSONParseError {
            return .failure(error)
        } catch {
            return .failure(JSONParseError(message: error.localizedDescription, line: 1, column: 1))
        }
    }
}
