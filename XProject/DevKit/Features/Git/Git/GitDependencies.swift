import Foundation

private enum GitServiceKey: DependencyKey {
    static let liveValue: any GitServiceProtocol = GitCLIService()
}

public extension DependencyValues {
    /// The ambient git engine. Injected wherever git operations are performed,
    /// so tests substitute a scripted service.
    var gitService: any GitServiceProtocol {
        get { self[GitServiceKey.self] }
        set { self[GitServiceKey.self] = newValue }
    }
}
