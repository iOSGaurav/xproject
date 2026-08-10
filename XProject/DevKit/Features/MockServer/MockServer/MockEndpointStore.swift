import AppKit
import Foundation
import Observation
import UniformTypeIdentifiers

/// The observable state and behavior of the Mock Server.
///
/// Owns the ``MockHTTPServer``, persists endpoint definitions to a JSON config
/// file, and manages the JSON response files that back file-sourced endpoints.
@MainActor
@Observable
public final class MockEndpointStore {
    public var endpoints: [MockEndpoint] = [] {
        didSet {
            server.setEndpoints(endpoints)
            persist()
        }
    }

    public var port: String = "8080"
    public var selectedEndpointID: UUID?
    public private(set) var status: MockServerStatus = .stopped
    public private(set) var requestLog: [MockRequestLog] = []
    public var errorMessage: String?

    private let server = MockHTTPServer()
    private let logger = DevKitLogger(category: .network)
    private static let logLimit = 200

    public init() {
        load()
        observeServer()
    }

    public var isRunning: Bool { status.isRunning }
    public var baseURL: String { "http://localhost:\(port)" }

    // MARK: Server control

    public func start() {
        guard let value = UInt16(port), value > 0 else {
            errorMessage = "Enter a valid port between 1 and 65535."
            return
        }
        errorMessage = nil
        server.setEndpoints(endpoints)
        server.start(port: value)
    }

    public func stop() {
        server.stop()
    }

    public func toggle() {
        isRunning ? stop() : start()
    }

    public func clearLog() {
        requestLog.removeAll()
    }

    private func observeServer() {
        let statusStream = server.statusStream
        let logStream = server.logStream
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
    }

    private func appendLog(_ entry: MockRequestLog) {
        requestLog.insert(entry, at: 0)
        if requestLog.count > Self.logLimit {
            requestLog.removeLast(requestLog.count - Self.logLimit)
        }
    }

    // MARK: Endpoints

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

    // MARK: Response files

    /// Picks an existing JSON file to serve for the endpoint.
    public func chooseFile(for id: UUID) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.json]
        panel.prompt = "Use File"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        mutate(id) {
            $0.filePath = url.path
            $0.source = .file
        }
    }

    /// Writes the endpoint's current inline body to a new JSON file, switches the
    /// endpoint to file-backed, and opens the file for editing.
    public func saveBodyToFile(for id: UUID) {
        guard let endpoint = endpoints.first(where: { $0.id == id }) else { return }
        Self.ensureDirectories()

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.directoryURL = Self.responsesDirectory
        panel.nameFieldStringValue = "\(Self.slug(endpoint.path)).json"
        panel.prompt = "Save"
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let contents = endpoint.inlineBody.isEmpty ? "{\n  \n}\n" : endpoint.inlineBody
        do {
            try contents.write(to: url, atomically: true, encoding: .utf8)
            mutate(id) {
                $0.filePath = url.path
                $0.source = .file
            }
            NSWorkspace.shared.open(url)
        } catch {
            errorMessage = "Couldn’t write the response file."
            logger.error("Mock response file write failed: \(String(describing: error))")
        }
    }

    public func openFile(for id: UUID) {
        guard let endpoint = endpoints.first(where: { $0.id == id }), !endpoint.filePath.isEmpty else { return }
        NSWorkspace.shared.open(URL(fileURLWithPath: endpoint.filePath))
    }

    public func revealConfigFolder() {
        Self.ensureDirectories()
        NSWorkspace.shared.activateFileViewerSelecting([Self.responsesDirectory])
    }

    private func mutate(_ id: UUID, _ transform: (inout MockEndpoint) -> Void) {
        guard let index = endpoints.firstIndex(where: { $0.id == id }) else { return }
        transform(&endpoints[index])
    }

    // MARK: Persistence

    private func load() {
        Self.ensureDirectories()
        guard let data = try? Data(contentsOf: Self.endpointsFile),
              let decoded = try? JSONDecoder().decode([MockEndpoint].self, from: data),
              !decoded.isEmpty
        else {
            endpoints = [MockEndpoint(name: "Sample", path: "/hello")]
            return
        }
        endpoints = decoded
    }

    private func persist() {
        Self.ensureDirectories()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(endpoints) else { return }
        try? data.write(to: Self.endpointsFile, options: .atomic)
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

    private static var endpointsFile: URL {
        configDirectory.appendingPathComponent("endpoints.json")
    }

    private static func ensureDirectories() {
        try? FileManager.default.createDirectory(at: responsesDirectory, withIntermediateDirectories: true)
    }

    private static func slug(_ path: String) -> String {
        let trimmed = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let cleaned = trimmed.replacingOccurrences(of: "/", with: "-")
        return cleaned.isEmpty ? "response" : cleaned
    }
}
