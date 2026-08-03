import Foundation

/// Severity levels a plugin may log at through its ``PluginContext``.
public enum PluginLogLevel: String, Sendable, Codable, CaseIterable {
    case debug
    case info
    case warning
    case error
}

/// A network request a plugin asks the host to perform.
///
/// Deliberately independent of the host's internal networking types so the
/// plugin ABI stays stable even if the host's implementation changes.
public struct PluginHTTPRequest: Sendable, Hashable {
    public enum Method: String, Sendable, Hashable {
        case get = "GET"
        case post = "POST"
        case put = "PUT"
        case patch = "PATCH"
        case delete = "DELETE"
    }

    public var url: URL
    public var method: Method
    public var headers: [String: String]
    public var body: Data?

    public init(
        url: URL,
        method: Method = .get,
        headers: [String: String] = [:],
        body: Data? = nil
    ) {
        self.url = url
        self.method = method
        self.headers = headers
        self.body = body
    }
}

/// The result of a plugin-requested network call.
public struct PluginHTTPResponse: Sendable {
    public let statusCode: Int
    public let headers: [String: String]
    public let body: Data

    public init(statusCode: Int, headers: [String: String], body: Data) {
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
    }
}

/// A subprocess a plugin asks the host to run (gated by `.shell`).
public struct PluginProcessInvocation: Sendable, Hashable {
    public var executablePath: String
    public var arguments: [String]
    public var workingDirectory: String?
    public var environment: [String: String]

    public init(
        executablePath: String,
        arguments: [String] = [],
        workingDirectory: String? = nil,
        environment: [String: String] = [:]
    ) {
        self.executablePath = executablePath
        self.arguments = arguments
        self.workingDirectory = workingDirectory
        self.environment = environment
    }
}

/// The captured result of a subprocess run on a plugin's behalf.
public struct PluginProcessResult: Sendable {
    public let standardOutput: String
    public let standardError: String
    public let exitCode: Int32

    public init(standardOutput: String, standardError: String, exitCode: Int32) {
        self.standardOutput = standardOutput
        self.standardError = standardError
        self.exitCode = exitCode
    }

    public var didSucceed: Bool { exitCode == 0 }
}
