import AppKit
import Darwin
import Foundation
import Observation
import UniformTypeIdentifiers

/// The observable state and behavior of the Mock Server.
@MainActor
@Observable
public final class MockEndpointStore {
    public var endpoints: [MockEndpoint] = [] {
        didSet {
            server.setEndpoints(endpoints)
            schedulePersist()
        }
    }

    public var proxy = MockProxyConfig() {
        didSet {
            server.setProxy(proxy)
            schedulePersist()
        }
    }

    public var port: String = "8080"
    public var selectedEndpointID: UUID?
    public private(set) var status: MockServerStatus = .stopped
    public private(set) var requestLog: [MockRequestLog] = []
    public var errorMessage: String?
    public var testOutput: String?

    private let server = MockHTTPServer()
    private let logger = DevKitLogger(category: .network)
    private var persistTask: Task<Void, Never>?

    private static let logLimit = 1000

    public init() {
        load()
        server.setEndpoints(endpoints)
        server.setProxy(proxy)
        observeServer()
    }

    public var isRunning: Bool { status.isRunning }
    public var baseURL: String { "http://localhost:\(port)" }

    /// The server's address on the local network, for testing from a simulator
    /// or device. `nil` when no non-loopback IPv4 address is available.
    public var lanBaseURL: String? {
        Self.lanIPAddress().map { "http://\($0):\(port)" }
    }

    // MARK: Server control

    public func start() {
        guard let value = UInt16(port), value > 0 else {
            errorMessage = "Enter a valid port between 1 and 65535."
            return
        }
        errorMessage = nil
        server.setEndpoints(endpoints)
        server.setProxy(proxy)
        server.start(port: value)
    }

    public func stop() { server.stop() }
    public func toggle() { isRunning ? stop() : start() }
    public func clearLog() { requestLog.removeAll() }

    private func observeServer() {
        let statusStream = server.statusStream
        let logStream = server.logStream
        let recordStream = server.recordStream
        Task { [weak self] in
            for await status in statusStream {
                self?.status = status
                if case let .failed(reason) = status { self?.errorMessage = reason }
            }
        }
        Task { [weak self] in
            for await entry in logStream {
                self?.appendLog(entry)
            }
        }
        Task { [weak self] in
            for await endpoint in recordStream {
                self?.recordEndpoint(endpoint)
            }
        }
    }

    private func appendLog(_ entry: MockRequestLog) {
        requestLog.insert(entry, at: 0)
        if requestLog.count > Self.logLimit {
            requestLog.removeLast(requestLog.count - Self.logLimit)
        }
    }

    private func recordEndpoint(_ endpoint: MockEndpoint) {
        // Avoid duplicating an already-recorded path+method.
        guard !endpoints.contains(where: { $0.method == endpoint.method && $0.path == endpoint.path }) else { return }
        endpoints.append(endpoint)
    }

    // MARK: Endpoints & responses

    public var selectedEndpoint: MockEndpoint? {
        guard let selectedEndpointID else { return nil }
        return endpoints.first { $0.id == selectedEndpointID }
    }

    public func addEndpoint() {
        let endpoint = MockEndpoint()
        endpoints.append(endpoint)
        selectedEndpointID = endpoint.id
    }

    public func removeEndpoint(id: UUID) {
        endpoints.removeAll { $0.id == id }
        if selectedEndpointID == id { selectedEndpointID = endpoints.first?.id }
    }

    public func duplicateEndpoint(id: UUID) {
        guard let source = endpoints.first(where: { $0.id == id }) else { return }
        let copy = MockEndpoint(
            name: source.name + " Copy",
            method: source.method,
            path: source.path,
            matchRules: source.matchRules,
            responses: source.responses,
            strategy: source.strategy,
            delayMilliseconds: source.delayMilliseconds,
            isEnabled: source.isEnabled
        )
        endpoints.append(copy)
        selectedEndpointID = copy.id
    }

    public func addResponse(to endpointID: UUID) {
        mutate(endpointID) {
            let index = $0.responses.count + 1
            $0.responses.append(MockResponse(name: "Response \(index)"))
        }
    }

    public func removeResponse(_ responseID: UUID, from endpointID: UUID) {
        mutate(endpointID) {
            guard $0.responses.count > 1 else { return }
            $0.responses.removeAll { $0.id == responseID }
        }
    }

    // MARK: Response files

    public func chooseFile(endpointID: UUID, responseID: UUID) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.json]
        panel.prompt = "Use File"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        mutateResponse(endpointID, responseID) {
            $0.filePath = url.path
            $0.source = .file
        }
    }

    public func saveBodyToFile(endpointID: UUID, responseID: UUID) {
        guard let endpoint = endpoints.first(where: { $0.id == endpointID }),
              let response = endpoint.responses.first(where: { $0.id == responseID }) else { return }
        Self.ensureDirectories()

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.directoryURL = Self.responsesDirectory
        panel.nameFieldStringValue = "\(Self.slug(endpoint.path)).json"
        panel.prompt = "Save"
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let contents = response.inlineBody.isEmpty ? "{\n  \n}\n" : response.inlineBody
        do {
            try contents.write(to: url, atomically: true, encoding: .utf8)
            mutateResponse(endpointID, responseID) {
                $0.filePath = url.path
                $0.source = .file
            }
            NSWorkspace.shared.open(url)
        } catch {
            errorMessage = "Couldn’t write the response file."
        }
    }

    public func openFile(endpointID: UUID, responseID: UUID) {
        guard let response = endpoints.first(where: { $0.id == endpointID })?.responses.first(where: { $0.id == responseID }),
              !response.filePath.isEmpty else { return }
        NSWorkspace.shared.open(URL(fileURLWithPath: response.filePath))
    }

    public func revealConfigFolder() {
        Self.ensureDirectories()
        NSWorkspace.shared.activateFileViewerSelecting([Self.responsesDirectory])
    }

    // MARK: Import / export

    public func exportConfig() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "mock-config.json"
        panel.prompt = "Export"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(MockServerConfig(endpoints: endpoints, proxy: proxy)).write(to: url, options: .atomic)
        } catch {
            errorMessage = "Export failed."
        }
    }

    public func importConfig() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.json]
        panel.prompt = "Import"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let data = try Data(contentsOf: url)
            if let config = try? JSONDecoder().decode(MockServerConfig.self, from: data) {
                endpoints = config.endpoints
                proxy = config.proxy
            } else {
                endpoints = try OpenAPIImporter.endpoints(from: data)
            }
            selectedEndpointID = endpoints.first?.id
        } catch {
            errorMessage = "Import failed: not a mock config or supported OpenAPI file."
        }
    }

    // MARK: cURL & test

    public func curl(for endpoint: MockEndpoint) -> String {
        var command = "curl -i -X \(endpoint.method.rawValue)"
        let headerRules = endpoint.matchRules.filter { $0.target == .header && !$0.key.isEmpty }
        for rule in headerRules {
            command += " -H \"\(rule.key): \(rule.value)\""
        }
        command += " \"\(baseURL)\(endpoint.path)\""
        return command
    }

    public func test(_ endpoint: MockEndpoint) async {
        guard let url = URL(string: "\(baseURL)\(endpoint.path)") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            testOutput = "HTTP \(code)\n\n" + String(decoding: data, as: UTF8.self)
        } catch {
            testOutput = "Request failed — is the server running?\n\(error.localizedDescription)"
        }
    }

    // MARK: Mutation helpers

    private func mutate(_ endpointID: UUID, _ transform: (inout MockEndpoint) -> Void) {
        guard let index = endpoints.firstIndex(where: { $0.id == endpointID }) else { return }
        transform(&endpoints[index])
    }

    private func mutateResponse(_ endpointID: UUID, _ responseID: UUID, _ transform: (inout MockResponse) -> Void) {
        guard let endpointIndex = endpoints.firstIndex(where: { $0.id == endpointID }),
              let responseIndex = endpoints[endpointIndex].responses.firstIndex(where: { $0.id == responseID }) else { return }
        transform(&endpoints[endpointIndex].responses[responseIndex])
    }

    // MARK: Validation

    public static func isValidJSON(_ string: String) -> Bool {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        guard let data = trimmed.data(using: .utf8) else { return false }
        return (try? JSONSerialization.jsonObject(with: data)) != nil
    }

    // MARK: Persistence

    private func schedulePersist() {
        persistTask?.cancel()
        persistTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            self?.persist()
        }
    }

    private func load() {
        Self.ensureDirectories()
        guard let data = try? Data(contentsOf: Self.configFile),
              let config = try? JSONDecoder().decode(MockServerConfig.self, from: data),
              !config.endpoints.isEmpty
        else {
            endpoints = [MockEndpoint(name: "Sample", path: "/hello")]
            return
        }
        endpoints = config.endpoints
        proxy = config.proxy
    }

    private func persist() {
        Self.ensureDirectories()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(MockServerConfig(endpoints: endpoints, proxy: proxy)) else { return }
        try? data.write(to: Self.configFile, options: .atomic)
    }

    // MARK: Locations

    private static var configDirectory: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DevKit/MockServer", isDirectory: true)
    }

    private static var responsesDirectory: URL {
        configDirectory.appendingPathComponent("responses", isDirectory: true)
    }

    private static var configFile: URL {
        configDirectory.appendingPathComponent("config.json")
    }

    private static func ensureDirectories() {
        try? FileManager.default.createDirectory(at: responsesDirectory, withIntermediateDirectories: true)
    }

    private static func slug(_ path: String) -> String {
        let cleaned = path
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "")
        return cleaned.isEmpty ? "response" : cleaned
    }

    /// The first non-loopback IPv4 address of an active interface.
    private static func lanIPAddress() -> String? {
        var address: String?
        var pointer: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&pointer) == 0, let first = pointer else { return nil }
        defer { freeifaddrs(pointer) }

        var node: UnsafeMutablePointer<ifaddrs>? = first
        while let current = node {
            defer { node = current.pointee.ifa_next }
            let flags = Int32(current.pointee.ifa_flags)
            guard flags & IFF_UP == IFF_UP, flags & IFF_LOOPBACK == 0,
                  let sockaddr = current.pointee.ifa_addr,
                  sockaddr.pointee.sa_family == UInt8(AF_INET) else { continue }

            let name = String(cString: current.pointee.ifa_name)
            guard name == "en0" || name == "en1" else { continue }

            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(sockaddr, socklen_t(current.pointee.ifa_addr.pointee.sa_len),
                           &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0
            {
                address = String(cString: host)
                break
            }
        }
        return address
    }
}
