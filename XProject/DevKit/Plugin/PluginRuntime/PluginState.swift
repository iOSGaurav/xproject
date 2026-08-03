import Foundation

/// The lifecycle state of an installed plugin.
public enum PluginState: String, Sendable, Hashable, Codable {
    case installed
    case resolved
    case active
    case inactive
    case failed
}

/// The host's record of an installed plugin and its current status.
public struct InstalledPlugin: Sendable, Identifiable {
    public let manifest: PluginManifest
    /// The on-disk bundle, or `nil` for in-process (built-in) plugins.
    public let bundleURL: URL?
    public var state: PluginState
    public var grantedCapabilities: Set<PluginCapability>
    public var failureReason: String?

    public var id: String { manifest.id }

    public init(
        manifest: PluginManifest,
        bundleURL: URL?,
        state: PluginState = .installed,
        grantedCapabilities: Set<PluginCapability> = [],
        failureReason: String? = nil
    ) {
        self.manifest = manifest
        self.bundleURL = bundleURL
        self.state = state
        self.grantedCapabilities = grantedCapabilities
        self.failureReason = failureReason
    }

    /// Capabilities the plugin requested but has not been granted.
    public var pendingCapabilities: Set<PluginCapability> {
        Set(manifest.permissions.map(\.capability)).subtracting(grantedCapabilities)
    }
}
