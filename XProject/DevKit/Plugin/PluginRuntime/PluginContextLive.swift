import Foundation

/// The concrete ``PluginContext`` bound to a single plugin.
///
/// Every protected operation first asks the ``PermissionBroker`` to verify the
/// plugin holds the required capability, and file access is additionally
/// confined to the plugin's granted scopes. This is where the plugin security
/// policy is actually enforced at runtime.
///
/// The type is `Sendable`: all stored state is immutable and either a value or
/// an actor, so a single context can be shared across the plugin's tasks.
public final class PluginContextLive: PluginContext {
    public let pluginID: String

    private let broker: PermissionBroker
    private let storage: PluginStorage
    private let commandCenter: PluginCommandCenter
    private let httpClient: any HTTPClient
    private let logger: DevKitLogger
    private let readScopes: [String]
    private let writeScopes: [String]

    public init(
        pluginID: String,
        broker: PermissionBroker,
        storage: PluginStorage,
        commandCenter: PluginCommandCenter,
        httpClient: any HTTPClient,
        readScopes: [String],
        writeScopes: [String]
    ) {
        self.pluginID = pluginID
        self.broker = broker
        self.storage = storage
        self.commandCenter = commandCenter
        self.httpClient = httpClient
        self.logger = DevKitLogger(category: .plugin)
        self.readScopes = readScopes
        self.writeScopes = writeScopes
    }

    public func log(_ level: PluginLogLevel, _ message: String) {
        let line = "[\(pluginID)] \(message)"
        switch level {
        case .debug: logger.debug(line)
        case .info: logger.info(line)
        case .warning: logger.warning(line)
        case .error: logger.error(line)
        }
    }

    public func register(command: PluginCommand) async throws {
        try await broker.check(.commands, for: pluginID)
        await commandCenter.register(command, for: pluginID)
    }

    public func readFile(atPath path: String) async throws -> Data {
        try await broker.check(.fileSystemRead, for: pluginID)
        try ensureWithinScope(path, scopes: readScopes)
        do {
            return try Data(contentsOf: URL(fileURLWithPath: path))
        } catch {
            throw PluginError.loadFailed(reason: "Failed to read \(path): \(error)")
        }
    }

    public func writeFile(_ data: Data, toPath path: String) async throws {
        try await broker.check(.fileSystemWrite, for: pluginID)
        try ensureWithinScope(path, scopes: writeScopes)
        do {
            try data.write(to: URL(fileURLWithPath: path), options: .atomic)
        } catch {
            throw PluginError.loadFailed(reason: "Failed to write \(path): \(error)")
        }
    }

    public func send(_ request: PluginHTTPRequest) async throws -> PluginHTTPResponse {
        try await broker.check(.network, for: pluginID)
        let httpRequest = HTTPRequest(
            url: request.url,
            method: HTTPMethod(rawValue: request.method.rawValue) ?? .get,
            headers: request.headers,
            body: request.body
        )
        let response = try await httpClient.send(httpRequest)
        return PluginHTTPResponse(
            statusCode: response.statusCode,
            headers: response.headers,
            body: response.body
        )
    }

    public func run(_ invocation: PluginProcessInvocation) async throws -> PluginProcessResult {
        try await broker.check(.shell, for: pluginID)
        return try await ProcessRunner.run(invocation)
    }

    public func storageValue(forKey key: String) async throws -> String? {
        try await broker.check(.persistentStorage, for: pluginID)
        return await storage.value(forKey: key, pluginID: pluginID)
    }

    public func setStorageValue(_ value: String?, forKey key: String) async throws {
        try await broker.check(.persistentStorage, for: pluginID)
        try await storage.setValue(value, forKey: key, pluginID: pluginID)
    }

    public func postNotification(title: String, body: String) async throws {
        try await broker.check(.notifications, for: pluginID)
        await NotificationPoster.post(title: title, body: body)
    }

    /// Confirms `path` falls within one of the granted scopes. An empty scope
    /// list means the capability was granted without narrowing, so any path is
    /// allowed (the capability check already gated access).
    private func ensureWithinScope(_ path: String, scopes: [String]) throws {
        guard !scopes.isEmpty else { return }
        let target = URL(fileURLWithPath: path).standardizedFileURL.path
        for scope in scopes {
            let root = URL(fileURLWithPath: scope).standardizedFileURL.path
            if target == root || target.hasPrefix(root + "/") {
                return
            }
        }
        throw PluginError.pathOutsideScope(path: path)
    }
}
