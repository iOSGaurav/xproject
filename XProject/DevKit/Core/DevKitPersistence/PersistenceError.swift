import Foundation

/// Errors originating from the persistence layer.
public enum PersistenceError: DevKitError {
    case containerInitializationFailed(reason: String)
    case notFound(id: String)
    case saveFailed(reason: String)
    case fetchFailed(reason: String)

    public var code: String {
        switch self {
        case .containerInitializationFailed: "persistence.container.initFailed"
        case .notFound: "persistence.record.notFound"
        case .saveFailed: "persistence.save.failed"
        case .fetchFailed: "persistence.fetch.failed"
        }
    }

    public var message: String {
        switch self {
        case .containerInitializationFailed:
            "The data store could not be opened."
        case let .notFound(id):
            "No record was found for identifier \(id)."
        case .saveFailed:
            "Changes could not be saved."
        case .fetchFailed:
            "Records could not be loaded."
        }
    }

    public var underlyingDescription: String? {
        switch self {
        case let .containerInitializationFailed(reason),
             let .saveFailed(reason),
             let .fetchFailed(reason):
            reason
        case .notFound:
            nil
        }
    }
}
