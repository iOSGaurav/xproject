import AppKit
import Foundation
import Observation
import UniformTypeIdentifiers

/// The observable state and behavior of the Firebase config inspector.
@MainActor
@Observable
public final class FirebaseStore {
    public private(set) var config: FirebaseConfig?
    public var errorMessage: String?

    private let logger = DevKitLogger(category: .app)

    public init() {}

    public func openFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.propertyList, .json]
        panel.prompt = "Open"
        guard panel.runModal() == .OK, let url = panel.url else { return }

        do {
            config = try FirebaseConfigParser.parse(url: url)
            errorMessage = nil
        } catch {
            config = nil
            errorMessage = (error as? any DevKitError)?.message ?? "The file could not be read."
            logger.error("Firebase config parse failed: \(String(describing: error))")
        }
    }

    public func copy(_ entry: FirebaseConfigEntry) {
        Clipboard.copy(entry.value)
    }
}
