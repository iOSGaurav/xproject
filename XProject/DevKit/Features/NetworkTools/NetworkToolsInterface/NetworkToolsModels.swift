import Foundation

/// The tools offered in the Network Tools section.
public enum NetworkTool: String, Sendable, CaseIterable, Identifiable {
    case dns
    case ping
    case ports
    case certificate

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dns: "DNS Lookup"
        case .ping: "Ping"
        case .ports: "Port Scan"
        case .certificate: "TLS Certificate"
        }
    }

    public var systemImage: String {
        switch self {
        case .dns: "globe"
        case .ping: "wave.3.right"
        case .ports: "point.3.filled.connected.trianglepath.dotted"
        case .certificate: "lock.shield"
        }
    }

    public var detail: String {
        switch self {
        case .dns: "Resolve a host to IP addresses."
        case .ping: "Measure round-trip latency."
        case .ports: "Check common ports for connectivity."
        case .certificate: "Inspect a server's TLS certificate chain."
        }
    }
}

/// A resolved DNS record.
public struct DNSRecord: Identifiable, Sendable, Hashable {
    public let type: String
    public let value: String
    public var id: String { "\(type)-\(value)" }

    public init(type: String, value: String) {
        self.type = type
        self.value = value
    }
}

/// The parsed result of a ping run.
public struct PingResult: Sendable, Hashable {
    public let host: String
    public let transmitted: Int
    public let received: Int
    public let packetLossPercent: Double
    public let averageMilliseconds: Double?
    public let times: [Double]
    public let rawOutput: String

    public init(
        host: String,
        transmitted: Int,
        received: Int,
        packetLossPercent: Double,
        averageMilliseconds: Double?,
        times: [Double],
        rawOutput: String
    ) {
        self.host = host
        self.transmitted = transmitted
        self.received = received
        self.packetLossPercent = packetLossPercent
        self.averageMilliseconds = averageMilliseconds
        self.times = times
        self.rawOutput = rawOutput
    }
}

/// The connectivity result for a single port.
public struct PortResult: Identifiable, Sendable, Hashable {
    public let port: UInt16
    public let serviceName: String
    public let isOpen: Bool
    public var id: UInt16 { port }

    public init(port: UInt16, serviceName: String, isOpen: Bool) {
        self.port = port
        self.serviceName = serviceName
        self.isOpen = isOpen
    }
}

/// A single certificate in a server's TLS chain.
public struct CertificateInfo: Identifiable, Sendable, Hashable {
    public let index: Int
    public let subject: String
    public let notValidBefore: Date?
    public let notValidAfter: Date?
    public var id: Int { index }

    public var isExpired: Bool {
        guard let notValidAfter else { return false }
        return notValidAfter < Date()
    }

    public init(index: Int, subject: String, notValidBefore: Date?, notValidAfter: Date?) {
        self.index = index
        self.subject = subject
        self.notValidBefore = notValidBefore
        self.notValidAfter = notValidAfter
    }
}
