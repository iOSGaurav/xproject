import Foundation

/// A parsed deep link into the application, e.g. `devkit://git/commit/abc123`.
///
/// The app registers a custom URL scheme; incoming URLs are parsed into a
/// `DeepLink` and dispatched to the owning feature via ``DeepLinkHandler``.
public struct DeepLink: Hashable, Sendable {
    /// The routing host, typically the owning feature, e.g. `"git"`.
    public let feature: String
    /// The path components after the host, e.g. `["commit", "abc123"]`.
    public let path: [String]
    /// Parsed query parameters.
    public let parameters: [String: String]

    public init(feature: String, path: [String], parameters: [String: String] = [:]) {
        self.feature = feature
        self.path = path
        self.parameters = parameters
    }

    /// Parses a `devkit://` URL, returning `nil` when it is not a valid link.
    public init?(url: URL) {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let host = components.host, !host.isEmpty else {
            return nil
        }
        self.feature = host
        self.path = components.path
            .split(separator: "/")
            .map(String.init)
        self.parameters = Dictionary(
            (components.queryItems ?? []).compactMap { item in
                item.value.map { (item.name, $0) }
            },
            uniquingKeysWith: { _, latest in latest }
        )
    }
}

/// A feature-owned handler that can act on deep links addressed to it.
public protocol DeepLinkHandler: Sendable {
    /// The `feature` host this handler responds to.
    var feature: String { get }
    /// Handles the link, mutating navigation state as appropriate.
    @MainActor func handle(_ link: DeepLink, router: Router)
}
