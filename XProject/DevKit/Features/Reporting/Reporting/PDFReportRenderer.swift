import AppKit
import Foundation

/// Renders a ``Report`` to PDF by importing its HTML representation into an
/// attributed string and drawing it through an off-screen text view.
///
/// Runs on the main actor because HTML import and `NSTextView` layout are
/// AppKit-bound. Produces a single continuous page sized to the content — enough
/// for a faithful, shareable document without a full pagination engine.
@MainActor
public enum PDFReportRenderer {
    /// US Letter width in points (8.5in × 72), with a one-inch margin each side.
    private static let pageWidth: CGFloat = 612
    private static let margin: CGFloat = 36

    public static func render(_ report: Report) throws -> Data {
        let html = HTMLReportRenderer.render(report)
        guard let htmlData = html.data(using: .utf8) else {
            throw ReportExportError.pdfGenerationFailed
        }

        let attributed = try NSAttributedString(
            data: htmlData,
            options: [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue,
            ],
            documentAttributes: nil
        )

        let textWidth = pageWidth - margin * 2
        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: textWidth, height: 10))
        textView.isEditable = false
        textView.textContainerInset = NSSize(width: 0, height: 0)
        textView.textStorage?.setAttributedString(attributed)

        guard let layoutManager = textView.layoutManager,
              let container = textView.textContainer
        else {
            throw ReportExportError.pdfGenerationFailed
        }
        layoutManager.ensureLayout(for: container)
        let contentHeight = ceil(layoutManager.usedRect(for: container).height)

        // Draw onto a margined page so the PDF isn't flush to the edge.
        let page = FlippedContainerView(frame: NSRect(
            x: 0, y: 0, width: pageWidth, height: contentHeight + margin * 2
        ))
        textView.frame = NSRect(x: margin, y: margin, width: textWidth, height: contentHeight)
        page.addSubview(textView)

        return page.dataWithPDF(inside: page.bounds)
    }

    /// A plain container whose flipped coordinate space keeps the text view
    /// pinned to the top of the page.
    private final class FlippedContainerView: NSView {
        override var isFlipped: Bool { true }
    }
}
