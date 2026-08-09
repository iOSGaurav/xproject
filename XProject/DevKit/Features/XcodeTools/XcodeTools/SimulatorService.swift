import Foundation

/// A thin async wrapper over `xcrun simctl` for listing and controlling
/// simulators.
public enum SimulatorService {
    private static let xcrun = "/usr/bin/xcrun"

    /// Lists available simulators grouped by runtime, newest runtime first.
    public static func listRuntimeGroups() async throws -> [SimulatorRuntimeGroup] {
        let output = try await ProcessService.output(
            executablePath: xcrun,
            arguments: ["simctl", "list", "devices", "available", "--json"]
        )
        guard let data = output.data(using: .utf8) else { return [] }
        let list = try JSONDecoder().decode(SimctlList.self, from: data)

        return list.devices
            .map { runtimeID, devices in
                SimulatorRuntimeGroup(
                    runtimeID: runtimeID,
                    displayName: runtimeDisplayName(runtimeID),
                    devices: devices
                        .map { SimulatorDevice(udid: $0.udid, name: $0.name, state: $0.state, isAvailable: $0.isAvailable ?? true) }
                        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
                )
            }
            .filter { !$0.devices.isEmpty }
            .sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedDescending }
    }

    public static func boot(_ udid: String) async throws {
        try await runSimctl(["boot", udid])
        // Bring the Simulator app forward so the booted device is visible.
        _ = try? await ProcessService.run(executablePath: "/usr/bin/open", arguments: ["-a", "Simulator"])
    }

    public static func shutdown(_ udid: String) async throws {
        try await runSimctl(["shutdown", udid])
    }

    public static func erase(_ udid: String) async throws {
        try await runSimctl(["erase", udid])
    }

    private static func runSimctl(_ arguments: [String]) async throws {
        _ = try await ProcessService.output(executablePath: xcrun, arguments: ["simctl"] + arguments)
    }

    /// Turns a runtime identifier such as
    /// `com.apple.CoreSimulator.SimRuntime.iOS-17-5` into `iOS 17.5`.
    private static func runtimeDisplayName(_ runtimeID: String) -> String {
        let suffix = runtimeID.components(separatedBy: ".").last ?? runtimeID
        let parts = suffix.components(separatedBy: "-")
        guard parts.count >= 2 else { return suffix }
        let platform = parts[0]
        let version = parts.dropFirst().joined(separator: ".")
        return "\(platform) \(version)"
    }

    private struct SimctlList: Decodable {
        let devices: [String: [SimctlDevice]]
    }

    private struct SimctlDevice: Decodable {
        let udid: String
        let name: String
        let state: String
        let isAvailable: Bool?
    }
}
