import Foundation

/// Errors surfaced across the plugin system, from manifest validation through
/// loading, permission checks, and activation.
public enum PluginError: DevKitError {
    case invalidManifest(reason: String)
    case incompatibleHost(required: String, current: String)
    case dependencyUnsatisfied(dependency: String)
    case permissionDenied(capability: String)
    case pathOutsideScope(path: String)
    case loadFailed(reason: String)
    case activationFailed(reason: String)
    case notFound(id: String)

    public var code: String {
        switch self {
        case .invalidManifest: "plugin.manifest.invalid"
        case .incompatibleHost: "plugin.host.incompatible"
        case .dependencyUnsatisfied: "plugin.dependency.unsatisfied"
        case .permissionDenied: "plugin.permission.denied"
        case .pathOutsideScope: "plugin.permission.pathOutsideScope"
        case .loadFailed: "plugin.load.failed"
        case .activationFailed: "plugin.activation.failed"
        case .notFound: "plugin.notFound"
        }
    }

    public var message: String {
        switch self {
        case let .invalidManifest(reason):
            "The plugin manifest is invalid: \(reason)"
        case let .incompatibleHost(required, current):
            "This plugin requires DevKit \(required); this host is \(current)."
        case let .dependencyUnsatisfied(dependency):
            "A required plugin dependency is missing or incompatible: \(dependency)."
        case let .permissionDenied(capability):
            "The plugin attempted an action requiring the ‘\(capability)’ capability, which was not granted."
        case let .pathOutsideScope(path):
            "The plugin attempted to access ‘\(path)’, outside its granted scope."
        case let .loadFailed(reason):
            "The plugin could not be loaded: \(reason)"
        case let .activationFailed(reason):
            "The plugin failed to activate: \(reason)"
        case let .notFound(id):
            "No plugin is installed with identifier ‘\(id)’."
        }
    }

    public var isRetryable: Bool {
        switch self {
        case .loadFailed, .activationFailed: true
        default: false
        }
    }
}
