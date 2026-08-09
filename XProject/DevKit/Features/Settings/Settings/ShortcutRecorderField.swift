import AppKit
import Carbon.HIToolbox
import SwiftUI

/// A control that records a keyboard shortcut by capturing the next key
/// combination the user types.
///
/// Capturing a raw key chord is not expressible in pure SwiftUI, so this bridges
/// to an AppKit first-responder `NSView` that intercepts `keyDown` and reports
/// the resulting ``KeyboardShortcut``. Clicking the control arms it; the next
/// modified keystroke is captured, Escape cancels, and a chord without modifiers
/// is rejected (with a beep) to avoid shadowing plain typing.
struct ShortcutRecorderField: NSViewRepresentable {
    /// The currently-assigned shortcut, shown when not recording.
    let shortcut: KeyboardShortcut
    /// Invoked with the captured shortcut once a valid chord is entered.
    let onCapture: (KeyboardShortcut) -> Void

    func makeNSView(context _: Context) -> RecorderView {
        let view = RecorderView()
        view.configure(shortcut: shortcut, onCapture: onCapture)
        return view
    }

    func updateNSView(_ nsView: RecorderView, context _: Context) {
        nsView.configure(shortcut: shortcut, onCapture: onCapture)
    }

    /// The AppKit view that performs the capture.
    final class RecorderView: NSView {
        private var shortcut: KeyboardShortcut?
        private var onCapture: ((KeyboardShortcut) -> Void)?
        private var isRecording = false {
            didSet { needsDisplay = true }
        }

        func configure(shortcut: KeyboardShortcut, onCapture: @escaping (KeyboardShortcut) -> Void) {
            self.shortcut = shortcut
            self.onCapture = onCapture
            needsDisplay = true
        }

        override var acceptsFirstResponder: Bool { true }
        override var intrinsicContentSize: NSSize { NSSize(width: 96, height: 24) }
        override var isFlipped: Bool { true }

        override func becomeFirstResponder() -> Bool {
            isRecording = true
            return true
        }

        override func resignFirstResponder() -> Bool {
            isRecording = false
            return true
        }

        override func mouseDown(with _: NSEvent) {
            window?.makeFirstResponder(self)
        }

        override func keyDown(with event: NSEvent) {
            guard isRecording else {
                super.keyDown(with: event)
                return
            }

            // Escape cancels recording without changing the binding.
            if event.keyCode == UInt16(kVK_Escape) {
                window?.makeFirstResponder(nil)
                return
            }

            let modifiers = Self.modifiers(from: event.modifierFlags)
            guard let key = Self.key(for: event), !modifiers.isEmpty else {
                NSSound.beep()
                return
            }

            let captured = KeyboardShortcut(commandID: shortcut?.commandID ?? "", key: key, modifiers: modifiers)
            onCapture?(captured)
            window?.makeFirstResponder(nil)
        }

        override func draw(_: NSRect) {
            let radius: CGFloat = 5
            let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)

            (isRecording ? NSColor.controlAccentColor.withAlphaComponent(0.15) : NSColor.controlBackgroundColor).setFill()
            path.fill()
            (isRecording ? NSColor.controlAccentColor : NSColor.separatorColor).setStroke()
            path.lineWidth = 1
            path.stroke()

            let text = isRecording ? "Type shortcut…" : (shortcut?.displayString ?? "")
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                .foregroundColor: isRecording ? NSColor.controlAccentColor : NSColor.labelColor,
            ]
            let attributed = NSAttributedString(string: text, attributes: attributes)
            let size = attributed.size()
            let origin = NSPoint(
                x: (bounds.width - size.width) / 2,
                y: (bounds.height - size.height) / 2
            )
            attributed.draw(at: origin)
        }

        // MARK: Event mapping

        private static func modifiers(from flags: NSEvent.ModifierFlags) -> ShortcutModifiers {
            var result: ShortcutModifiers = []
            if flags.contains(.command) { result.insert(.command) }
            if flags.contains(.shift) { result.insert(.shift) }
            if flags.contains(.option) { result.insert(.option) }
            if flags.contains(.control) { result.insert(.control) }
            return result
        }

        private static func key(for event: NSEvent) -> String? {
            if let named = namedKeys[Int(event.keyCode)] { return named }
            guard let characters = event.charactersIgnoringModifiers, let first = characters.first else {
                return nil
            }
            return String(first).lowercased()
        }

        /// Special keys that have no meaningful character representation.
        private static let namedKeys: [Int: String] = [
            kVK_Return: "return",
            kVK_ANSI_KeypadEnter: "return",
            kVK_Space: "space",
            kVK_Tab: "tab",
            kVK_Delete: "delete",
            kVK_UpArrow: "up",
            kVK_DownArrow: "down",
            kVK_LeftArrow: "left",
            kVK_RightArrow: "right",
        ]
    }
}
