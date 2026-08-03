// The DevKit Plugin SDK.
//
// This is the single module third-party authors import. It re-exports the
// stable plugin contract plus the design system, so a plugin can build both its
// behavior and its UI without importing host internals.


import Foundation

public extension PluginContext {
    /// Performs a GET request and decodes the JSON response into `type`.
    ///
    /// A convenience over ``PluginContext/send(_:)`` for the common case; still
    /// subject to the `.network` capability.
    func fetchJSON<T: Decodable>(
        _ type: T.Type = T.self,
        from url: URL,
        headers: [String: String] = [:]
    ) async throws -> T {
        let response = try await send(
            PluginHTTPRequest(url: url, method: .get, headers: headers)
        )
        do {
            return try JSONDecoder().decode(T.self, from: response.body)
        } catch {
            throw PluginError.activationFailed(
                reason: "Failed to decode response from \(url): \(error)"
            )
        }
    }

    /// Logs at ``PluginLogLevel/info``.
    func info(_ message: String) { log(.info, message) }

    /// Logs at ``PluginLogLevel/error``.
    func reportError(_ message: String) { log(.error, message) }
}
