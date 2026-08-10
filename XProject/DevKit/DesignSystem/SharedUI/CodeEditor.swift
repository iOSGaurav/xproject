import AppKit
import SwiftUI

/// Formats JSON strings for the "pretty-print" affordances in editors.
public enum JSONFormatter {
    /// Returns a pretty-printed version of `string`, or `nil` if it isn't valid
    /// JSON.
    public static func prettyPrinted(_ string: String) -> String? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = trimmed.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data),
              let pretty = try? JSONSerialization.data(
                  withJSONObject: object,
                  options: [.prettyPrinted, .withoutEscapingSlashes]
              ) else { return nil }
        return String(decoding: pretty, as: UTF8.self)
    }
}

/// A monospaced code editor with a line-number gutter and optional JSON syntax
/// highlighting, bridged from `NSTextView`.
///
/// Bridging to AppKit is necessary because SwiftUI's `TextEditor` offers no line
/// numbers, syntax highlighting, or tab handling — the things that make a text
/// field feel like a code editor.
public struct CodeEditor: NSViewRepresentable {
    @Binding var text: String
    var isEditable: Bool
    var highlightsJSON: Bool

    public init(text: Binding<String>, isEditable: Bool = true, highlightsJSON: Bool = true) {
        _text = text
        self.isEditable = isEditable
        self.highlightsJSON = highlightsJSON
    }

    public func makeCoordinator() -> Coordinator { Coordinator(self) }

    public func makeNSView(context: Context) -> NSScrollView {
        let textView = NSTextView()
        textView.delegate = context.coordinator
        textView.isEditable = isEditable
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.allowsUndo = true
        textView.font = Self.font
        textView.textColor = .textColor
        textView.backgroundColor = .textBackgroundColor
        textView.textContainerInset = NSSize(width: 6, height: 8)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true

        let scrollView = NSScrollView()
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false

        let ruler = LineNumberRulerView(textView: textView)
        scrollView.verticalRulerView = ruler
        scrollView.hasVerticalRuler = true
        scrollView.rulersVisible = true

        context.coordinator.textView = textView
        context.coordinator.ruler = ruler
        textView.string = text
        context.coordinator.highlight()
        return scrollView
    }

    public func updateNSView(_: NSScrollView, context: Context) {
        guard let textView = context.coordinator.textView else { return }
        context.coordinator.parent = self
        textView.isEditable = isEditable
        if textView.string != text {
            let selected = textView.selectedRange()
            textView.string = text
            textView.setSelectedRange(NSRange(location: min(selected.location, text.utf16.count), length: 0))
            context.coordinator.highlight()
        }
    }

    private static let font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)

    // MARK: Coordinator

    public final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: CodeEditor
        weak var textView: NSTextView?
        weak var ruler: LineNumberRulerView?

        init(_ parent: CodeEditor) { self.parent = parent }

        public func textDidChange(_: Notification) {
            guard let textView else { return }
            parent.text = textView.string
            highlight()
            ruler?.needsDisplay = true
        }

        public func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            if selector == #selector(NSResponder.insertTab(_:)) {
                textView.insertText("  ", replacementRange: textView.selectedRange())
                return true
            }
            return false
        }

        func highlight() {
            guard parent.highlightsJSON, let storage = textView?.textStorage else { return }
            SyntaxHighlighter.highlightJSON(storage)
        }
    }
}

/// Applies JSON token colors to a text storage using regex passes.
private enum SyntaxHighlighter {
    private static let number = try? NSRegularExpression(pattern: "-?\\b\\d+(?:\\.\\d+)?(?:[eE][+-]?\\d+)?\\b")
    private static let keyword = try? NSRegularExpression(pattern: "\\b(?:true|false|null)\\b")
    private static let string = try? NSRegularExpression(pattern: "\"(?:\\\\.|[^\"\\\\])*\"")
    private static let key = try? NSRegularExpression(pattern: "\"(?:\\\\.|[^\"\\\\])*\"(?=\\s*:)")

    static func highlightJSON(_ storage: NSTextStorage) {
        let full = NSRange(location: 0, length: storage.length)
        storage.beginEditing()
        storage.removeAttribute(.foregroundColor, range: full)
        storage.addAttribute(.foregroundColor, value: NSColor.textColor, range: full)
        apply(number, to: storage, color: .systemBlue)
        apply(keyword, to: storage, color: .systemPurple)
        apply(string, to: storage, color: .systemRed)
        apply(key, to: storage, color: .systemTeal)
        storage.endEditing()
    }

    private static func apply(_ regex: NSRegularExpression?, to storage: NSTextStorage, color: NSColor) {
        guard let regex else { return }
        let text = storage.string
        let full = NSRange(location: 0, length: (text as NSString).length)
        for match in regex.matches(in: text, range: full) {
            storage.addAttribute(.foregroundColor, value: color, range: match.range)
        }
    }
}

/// Draws line numbers alongside a text view.
public final class LineNumberRulerView: NSRulerView {
    private weak var codeTextView: NSTextView?

    public init(textView: NSTextView) {
        codeTextView = textView
        super.init(scrollView: textView.enclosingScrollView, orientation: .verticalRuler)
        clientView = textView
        ruleThickness = 40
    }

    @available(*, unavailable)
    required init(coder _: NSCoder) { fatalError("init(coder:) is not supported") }

    override public func drawHashMarksAndLabels(in _: NSRect) {
        guard let textView = codeTextView,
              let layoutManager = textView.layoutManager,
              let container = textView.textContainer else { return }

        let content = textView.string as NSString
        let visibleRect = scrollView?.contentView.bounds ?? textView.visibleRect
        let inset = textView.textContainerInset.height

        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular),
            .foregroundColor: NSColor.tertiaryLabelColor,
        ]

        let glyphRange = layoutManager.glyphRange(forBoundingRect: visibleRect, in: container)
        let characterRange = layoutManager.characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)

        var lineNumber = 1
        if characterRange.location > 0 {
            content.enumerateSubstrings(
                in: NSRange(location: 0, length: characterRange.location),
                options: [.byLines, .substringNotRequired]
            ) { _, _, _, _ in lineNumber += 1 }
        }

        var index = characterRange.location
        let end = NSMaxRange(characterRange)
        while index <= end, index <= content.length {
            let lineRange = content.lineRange(for: NSRange(location: index, length: 0))
            let glyphIndex = layoutManager.glyphIndexForCharacter(at: lineRange.location)
            var effective = NSRange()
            let fragment = layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: &effective)
            let y = fragment.minY + inset - visibleRect.minY

            let label = "\(lineNumber)" as NSString
            let size = label.size(withAttributes: attributes)
            label.draw(
                at: NSPoint(x: ruleThickness - size.width - 4, y: y + (fragment.height - size.height) / 2),
                withAttributes: attributes
            )

            lineNumber += 1
            if lineRange.length == 0 { break }
            index = NSMaxRange(lineRange)
        }
    }
}
