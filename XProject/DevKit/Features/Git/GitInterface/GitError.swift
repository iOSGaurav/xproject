import Foundation

/// Errors surfaced by the git engine.
public enum GitError: DevKitError {
    case gitNotFound
    case notARepository(path: String)
    case commandFailed(command: String, status: Int32, stderr: String)
    case parseFailed(reason: String)

    public var code: String {
        switch self {
        case .gitNotFound: "git.executable.notFound"
        case .notARepository: "git.repository.invalid"
        case .commandFailed: "git.command.failed"
        case .parseFailed: "git.parse.failed"
        }
    }

    public var message: String {
        switch self {
        case .gitNotFound:
            "The git executable could not be found."
        case let .notARepository(path):
            "‘\(path)’ is not a git repository."
        case let .commandFailed(command, status, stderr):
            "git \(command) failed (\(status)): \(stderr)"
        case let .parseFailed(reason):
            "Failed to parse git output: \(reason)"
        }
    }

    public var underlyingDescription: String? {
        switch self {
        case let .commandFailed(_, _, stderr): stderr
        case let .parseFailed(reason): reason
        default: nil
        }
    }
}
