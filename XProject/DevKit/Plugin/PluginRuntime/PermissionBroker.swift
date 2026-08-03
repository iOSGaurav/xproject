import Foundation

/// The authority that records and enforces plugin capability grants.
///
/// Every ``PluginContext`` call consults the broker before touching a protected
/// resource. Because it is an actor, grants are read and mutated race-free even
/// as many plugins run concurrently.
public actor PermissionBroker {
    private var grants: [String: Set<PluginCapability>] = [:]

    public init() {}

    /// Replaces the full set of granted capabilities for a plugin.
    public func setGrants(_ capabilities: Set<PluginCapability>, for pluginID: String) {
        grants[pluginID] = capabilities
    }

    /// Adds a single capability grant.
    public func grant(_ capability: PluginCapability, to pluginID: String) {
        grants[pluginID, default: []].insert(capability)
    }

    /// Removes all grants for a plugin (e.g. on uninstall).
    public func revokeAll(for pluginID: String) {
        grants[pluginID] = nil
    }

    /// The capabilities currently granted to a plugin.
    public func granted(for pluginID: String) -> Set<PluginCapability> {
        grants[pluginID] ?? []
    }

    /// Throws ``PluginError/permissionDenied(capability:)`` unless the plugin
    /// holds the given capability.
    public func check(_ capability: PluginCapability, for pluginID: String) throws {
        guard grants[pluginID]?.contains(capability) == true else {
            throw PluginError.permissionDenied(capability: capability.rawValue)
        }
    }
}
