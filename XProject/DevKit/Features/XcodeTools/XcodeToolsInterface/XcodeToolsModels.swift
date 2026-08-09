import Foundation

/// The tools offered in the Xcode Tools section.
public enum XcodeTool: String, Sendable, CaseIterable, Identifiable {
    case simulators
    case derivedData
    case provisioning

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .simulators: "Simulators"
        case .derivedData: "DerivedData"
        case .provisioning: "Provisioning Profiles"
        }
    }

    public var systemImage: String {
        switch self {
        case .simulators: "iphone.gen3"
        case .derivedData: "internaldrive"
        case .provisioning: "checkmark.seal"
        }
    }

    public var detail: String {
        switch self {
        case .simulators: "Boot, shut down, and erase iOS simulators."
        case .derivedData: "Reclaim disk space from build caches."
        case .provisioning: "Inspect installed provisioning profiles."
        }
    }
}

/// A simulator device reported by `simctl`.
public struct SimulatorDevice: Identifiable, Sendable, Hashable {
    public let udid: String
    public let name: String
    public let state: String
    public let isAvailable: Bool

    public var id: String { udid }
    public var isBooted: Bool { state.caseInsensitiveCompare("Booted") == .orderedSame }

    public init(udid: String, name: String, state: String, isAvailable: Bool) {
        self.udid = udid
        self.name = name
        self.state = state
        self.isAvailable = isAvailable
    }
}

/// Simulators grouped under a single runtime (e.g. "iOS 17.5").
public struct SimulatorRuntimeGroup: Identifiable, Sendable, Hashable {
    public let runtimeID: String
    public let displayName: String
    public let devices: [SimulatorDevice]

    public var id: String { runtimeID }

    public init(runtimeID: String, displayName: String, devices: [SimulatorDevice]) {
        self.runtimeID = runtimeID
        self.displayName = displayName
        self.devices = devices
    }
}

/// A DerivedData subdirectory and its computed size on disk.
public struct DerivedDataEntry: Identifiable, Sendable, Hashable {
    public let path: String
    public let name: String
    public let sizeBytes: Int64
    public let modifiedAt: Date

    public var id: String { path }

    public init(path: String, name: String, sizeBytes: Int64, modifiedAt: Date) {
        self.path = path
        self.name = name
        self.sizeBytes = sizeBytes
        self.modifiedAt = modifiedAt
    }
}

/// A parsed provisioning profile.
public struct ProvisioningProfile: Identifiable, Sendable, Hashable {
    public let uuid: String
    public let name: String
    public let teamName: String
    public let teamIdentifier: String
    public let appIDName: String
    public let platforms: [String]
    public let creationDate: Date?
    public let expirationDate: Date?
    public let deviceCount: Int
    public let entitlementCount: Int
    public let filePath: String

    public var id: String { uuid }

    public var isExpired: Bool {
        guard let expirationDate else { return false }
        return expirationDate < Date()
    }

    public init(
        uuid: String,
        name: String,
        teamName: String,
        teamIdentifier: String,
        appIDName: String,
        platforms: [String],
        creationDate: Date?,
        expirationDate: Date?,
        deviceCount: Int,
        entitlementCount: Int,
        filePath: String
    ) {
        self.uuid = uuid
        self.name = name
        self.teamName = teamName
        self.teamIdentifier = teamIdentifier
        self.appIDName = appIDName
        self.platforms = platforms
        self.creationDate = creationDate
        self.expirationDate = expirationDate
        self.deviceCount = deviceCount
        self.entitlementCount = entitlementCount
        self.filePath = filePath
    }
}
