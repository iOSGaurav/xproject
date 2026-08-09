import Foundation
import OSLog

/// A structured logging facade over `os.Logger`.
///
/// Every log line is scoped to a fixed subsystem and a semantic ``Category``,
/// so entries can be filtered precisely in Console.app and `log stream`. All
/// interpolated content is marked `.public` deliberately: DevKit is a developer
/// tool with no end-user PII, and opaque `<private>` logs would defeat its
/// diagnostic purpose. Do not log secrets (tokens, passwords) through this API.
public struct DevKitLogger: Sendable {
    /// Semantic log channels, one per major subsystem.
    public enum Category: String, Sendable, CaseIterable {
        case app
        case workspace
        case projects
        case git
        case plugin
        case network
        case persistence
        case ai
        case ui
        case analyzer
        case security
        case search
        case settings
    }

    /// The reverse-DNS subsystem shared by all DevKit logs.
    public static let subsystem = "dev.devkit.app"

    private let logger: Logger
    public let category: Category

    public init(subsystem: String = DevKitLogger.subsystem, category: Category) {
        self.logger = Logger(subsystem: subsystem, category: category.rawValue)
        self.category = category
    }

    /// Verbose detail useful only while actively debugging. Not persisted.
    public func debug(_ message: String) {
        logger.debug("\(message, privacy: .public)")
    }

    /// Informational milestones in normal operation.
    public func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    /// Noteworthy events that are not errors but warrant attention.
    public func notice(_ message: String) {
        logger.notice("\(message, privacy: .public)")
    }

    /// Recoverable problems the app handled gracefully.
    public func warning(_ message: String) {
        logger.warning("\(message, privacy: .public)")
    }

    /// Errors that prevented an operation from completing.
    public func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }

    /// Convenience overload that renders any error, preferring the rich
    /// description of ``DevKitError`` conformers.
    public func error(_ error: any Error) {
        logger.error("\(String(describing: error), privacy: .public)")
    }

    /// Critical faults that likely indicate a bug or unrecoverable state.
    public func critical(_ message: String) {
        logger.critical("\(message, privacy: .public)")
    }
}
