import Foundation

/// Where a test notification is delivered.
public enum PushMode: String, Sendable, CaseIterable, Identifiable {
    case simulator
    case device

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .simulator: "Simulator"
        case .device: "Physical Device"
        }
    }

    public var systemImage: String {
        switch self {
        case .simulator: "iphone.gen3"
        case .device: "iphone.radiowaves.left.and.right"
        }
    }
}

/// The APNs environment a device push targets.
public enum APNsEnvironment: String, Sendable, CaseIterable, Identifiable, Codable {
    case sandbox
    case production

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .sandbox: "Sandbox (Development)"
        case .production: "Production"
        }
    }

    /// The APNs HTTP/2 host for this environment.
    public var host: String {
        switch self {
        case .sandbox: "api.sandbox.push.apple.com"
        case .production: "api.push.apple.com"
        }
    }
}

/// The iOS notification interruption level.
public enum InterruptionLevel: String, Sendable, CaseIterable, Identifiable, Codable {
    case passive
    case active
    case timeSensitive = "time-sensitive"
    case critical

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .passive: "Passive"
        case .active: "Active"
        case .timeSensitive: "Time Sensitive"
        case .critical: "Critical"
        }
    }
}

/// A composable APNs payload, including the fields needed for rich notifications.
public struct PushPayload: Sendable, Codable, Hashable {
    public var title: String
    public var subtitle: String
    public var body: String
    public var badge: String
    public var sound: String
    public var category: String
    public var threadID: String
    /// Enables `mutable-content`, required for a Notification Service Extension to
    /// enrich the notification (e.g. download an image attachment).
    public var mutableContent: Bool
    /// Sends a silent `content-available` push.
    public var contentAvailable: Bool
    public var interruptionLevel: InterruptionLevel?
    /// A media URL surfaced as `attachment-url` for a service extension to fetch.
    public var attachmentURL: String
    /// Additional top-level JSON merged into the payload.
    public var customJSON: String

    public init(
        title: String = "Hello 👋",
        subtitle: String = "",
        body: String = "This is a test notification from DevKit.",
        badge: String = "1",
        sound: String = "default",
        category: String = "",
        threadID: String = "",
        mutableContent: Bool = false,
        contentAvailable: Bool = false,
        interruptionLevel: InterruptionLevel? = nil,
        attachmentURL: String = "",
        customJSON: String = ""
    ) {
        self.title = title
        self.subtitle = subtitle
        self.body = body
        self.badge = badge
        self.sound = sound
        self.category = category
        self.threadID = threadID
        self.mutableContent = mutableContent
        self.contentAvailable = contentAvailable
        self.interruptionLevel = interruptionLevel
        self.attachmentURL = attachmentURL
        self.customJSON = customJSON
    }

    public static let `default` = PushPayload()
}

/// The non-secret configuration for a device push. The `.p8` key itself lives in
/// the Keychain, keyed by ``keyID``; only ``hasKey`` mirrors its presence here.
public struct APNsDeviceConfig: Sendable, Codable, Hashable {
    public var keyID: String
    public var teamID: String
    public var bundleID: String
    public var deviceToken: String
    public var environment: APNsEnvironment
    public var hasKey: Bool

    public init(
        keyID: String = "",
        teamID: String = "",
        bundleID: String = "",
        deviceToken: String = "",
        environment: APNsEnvironment = .sandbox,
        hasKey: Bool = false
    ) {
        self.keyID = keyID
        self.teamID = teamID
        self.bundleID = bundleID
        self.deviceToken = deviceToken
        self.environment = environment
        self.hasKey = hasKey
    }

    /// The Keychain account under which this key's `.p8` contents are stored.
    public var secureStoreKey: String { "apns.key.\(keyID)" }
}

/// The outcome of a send attempt.
public struct PushResult: Sendable, Hashable {
    public let isSuccess: Bool
    public let statusCode: Int?
    public let message: String
    public let apnsID: String?

    public init(isSuccess: Bool, statusCode: Int?, message: String, apnsID: String? = nil) {
        self.isSuccess = isSuccess
        self.statusCode = statusCode
        self.message = message
        self.apnsID = apnsID
    }
}
