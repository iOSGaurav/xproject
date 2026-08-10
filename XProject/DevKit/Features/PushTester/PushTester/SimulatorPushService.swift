import Foundation

/// Delivers a test notification to a booted simulator via `xcrun simctl push`.
public enum SimulatorPushService {
    /// The booted simulators eligible to receive a push.
    public static func bootedDevices() async -> [SimulatorDevice] {
        let groups = await (try? SimulatorService.listRuntimeGroups()) ?? []
        return groups.flatMap(\.devices).filter(\.isBooted)
    }

    public static func push(payloadData: Data, udid: String, bundleID: String) async throws -> PushResult {
        let fileURL = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("devkit-push-\(UUID().uuidString).apns")
        try payloadData.write(to: fileURL)
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let result = try await ProcessService.run(
            executablePath: "/usr/bin/xcrun",
            arguments: ["simctl", "push", udid, bundleID, fileURL.path]
        )

        if result.succeeded {
            return PushResult(isSuccess: true, statusCode: nil, message: "Delivered to the simulator.")
        }
        let error = result.standardError.trimmingCharacters(in: .whitespacesAndNewlines)
        return PushResult(
            isSuccess: false,
            statusCode: nil,
            message: error.isEmpty ? "simctl push failed. Is the app installed on the simulator?" : error
        )
    }
}
