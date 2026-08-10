import AppKit
import Foundation
import Observation
import UniformTypeIdentifiers

/// The observable state and behavior of the Push Notification tester.
///
/// Non-secret device configuration persists in `UserDefaults`; the `.p8` key
/// contents are held in the Keychain via ``SecureStore`` and loaded only when a
/// push is sent.
@MainActor
@Observable
public final class PushTesterStore {
    public var mode: PushMode = .simulator
    public var payload = PushPayload.default

    // Simulator
    public var simulatorBundleID = ""
    public private(set) var bootedDevices: [SimulatorDevice] = []
    public var selectedDeviceUDID: String?

    // Device (persisted; key lives in the Keychain)
    public var deviceConfig = APNsDeviceConfig() {
        didSet { persistDeviceConfig() }
    }

    public private(set) var result: Loadable<PushResult> = .idle

    private let secureStore: any SecureStore
    private let logger = DevKitLogger(category: .network)
    private var loadedKeyPEM: String?

    private static let defaultsKey = "devkit.push.deviceConfig"

    public init(secureStore: any SecureStore = KeychainSecureStore()) {
        self.secureStore = secureStore
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let stored = try? JSONDecoder().decode(APNsDeviceConfig.self, from: data)
        {
            deviceConfig = stored
        }
    }

    public var payloadPreview: String {
        PushPayloadBuilder.previewString(for: payload)
    }

    // MARK: Simulator

    public func loadSimulators() async {
        bootedDevices = await SimulatorPushService.bootedDevices()
        if selectedDeviceUDID == nil { selectedDeviceUDID = bootedDevices.first?.udid }
    }

    // MARK: Device key

    /// Prompts for a `.p8` file, stores its contents in the Keychain, and infers
    /// the Key ID from the standard `AuthKey_XXXX.p8` filename when possible.
    public func loadKeyFile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        if let p8 = UTType(filenameExtension: "p8") { panel.allowedContentTypes = [p8] }
        panel.prompt = "Use Key"
        guard panel.runModal() == .OK, let url = panel.url,
              let pem = try? String(contentsOf: url, encoding: .utf8) else { return }

        loadedKeyPEM = pem
        if let inferred = inferKeyID(from: url.lastPathComponent) {
            deviceConfig.keyID = inferred
        }
        deviceConfig.hasKey = true

        if !deviceConfig.keyID.isEmpty {
            let key = deviceConfig.secureStoreKey
            Task { try? await secureStore.set(pem, forKey: key) }
        }
    }

    private func inferKeyID(from fileName: String) -> String? {
        // Apple names auth keys "AuthKey_<KEYID>.p8".
        guard fileName.hasPrefix("AuthKey_"), fileName.hasSuffix(".p8") else { return nil }
        return String(fileName.dropFirst("AuthKey_".count).dropLast(".p8".count))
    }

    private func resolveKeyPEM() async -> String? {
        if let loadedKeyPEM { return loadedKeyPEM }
        guard !deviceConfig.keyID.isEmpty else { return nil }
        return try? await secureStore.string(forKey: deviceConfig.secureStoreKey)
    }

    // MARK: Sending

    public var canSend: Bool {
        guard !result.isLoading else { return false }
        switch mode {
        case .simulator:
            return selectedDeviceUDID != nil && !simulatorBundleID.trimmingCharacters(in: .whitespaces).isEmpty
        case .device:
            return deviceConfig.hasKey
                && !deviceConfig.keyID.isEmpty
                && !deviceConfig.teamID.isEmpty
                && !deviceConfig.bundleID.isEmpty
                && !deviceConfig.deviceToken.isEmpty
        }
    }

    public func send() async {
        let payloadData: Data
        do {
            payloadData = try PushPayloadBuilder.data(from: payload)
        } catch {
            result = .failed((error as? any DevKitError) ?? GenericError(code: "push.payload.invalid", wrapping: error))
            return
        }

        result = .loading
        do {
            switch mode {
            case .simulator:
                guard let udid = selectedDeviceUDID else { return }
                result = try await .loaded(SimulatorPushService.push(
                    payloadData: payloadData,
                    udid: udid,
                    bundleID: simulatorBundleID.trimmingCharacters(in: .whitespaces)
                ))
            case .device:
                guard let pem = await resolveKeyPEM() else {
                    result = .failed(GenericError(code: "push.apns.noKey", message: "Load your .p8 authentication key first."))
                    return
                }
                result = try await .loaded(APNsService.send(
                    payloadData: payloadData,
                    pushType: PushPayloadBuilder.pushType(for: payload),
                    config: deviceConfig,
                    keyPEM: pem
                ))
            }
        } catch {
            result = .failed((error as? any DevKitError) ?? GenericError(code: "push.send.failed", wrapping: error))
        }
    }

    private func persistDeviceConfig() {
        if let data = try? JSONEncoder().encode(deviceConfig) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }
}
