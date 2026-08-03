import Foundation

/// The host services surface handed to a plugin at activation.
///
/// Every method that touches a protected resource is gated by a
/// ``PluginCapability``: the host verifies the plugin was granted the matching
/// capability and throws ``PluginError/permissionDenied(capability:)`` if not.
/// A plugin never accesses the file system, network, or shell directly — it
/// asks the context, and the host mediates. This is the enforcement seam of the
/// entire plugin security model.
public protocol PluginContext: Sendable {
    /// The identifier of the plugin this context serves.
    var pluginID: String { get }

    /// Emits a log line attributed to the plugin. Always permitted.
    func log(_ level: PluginLogLevel, _ message: String)

    /// Contributes a command to the palette. Requires `.commands`.
    func register(command: PluginCommand) async throws

    /// Reads a file within a granted scope. Requires `.fileSystemRead`.
    func readFile(atPath path: String) async throws -> Data

    /// Writes a file within a granted scope. Requires `.fileSystemWrite`.
    func writeFile(_ data: Data, toPath path: String) async throws

    /// Performs an HTTP request. Requires `.network`.
    func send(_ request: PluginHTTPRequest) async throws -> PluginHTTPResponse

    /// Runs a subprocess. Requires `.shell`.
    func run(_ invocation: PluginProcessInvocation) async throws -> PluginProcessResult

    /// Reads a plugin-scoped stored value. Requires `.persistentStorage`.
    func storageValue(forKey key: String) async throws -> String?

    /// Writes a plugin-scoped stored value. Requires `.persistentStorage`.
    func setStorageValue(_ value: String?, forKey key: String) async throws

    /// Posts a user notification. Requires `.notifications`.
    func postNotification(title: String, body: String) async throws
}
