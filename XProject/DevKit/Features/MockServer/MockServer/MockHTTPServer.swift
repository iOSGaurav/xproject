import Foundation
import Network

/// A minimal HTTP/1.1 server that answers requests from a set of
/// ``MockEndpoint``s, built on the Network framework.
///
/// Each request is read, its request line parsed, and matched against the
/// current endpoints (by method and path). The response body is taken inline or
/// read live from the endpoint's JSON file, so editing the file changes the
/// response without a restart. The type is `@unchecked Sendable`: all mutable
/// state is confined to its serial queue or guarded by a lock, and it surfaces
/// status and request events through `AsyncStream`s the store consumes on the
/// main actor.
public final class MockHTTPServer: @unchecked Sendable {
    public let statusStream: AsyncStream<MockServerStatus>
    public let logStream: AsyncStream<MockRequestLog>

    private let statusContinuation: AsyncStream<MockServerStatus>.Continuation
    private let logContinuation: AsyncStream<MockRequestLog>.Continuation

    private let queue = DispatchQueue(label: "dev.devkit.mockserver", attributes: .concurrent)
    private let lock = NSLock()
    private var endpoints: [MockEndpoint] = []
    private var listener: NWListener?

    public init() {
        (statusStream, statusContinuation) = AsyncStream.makeStream()
        (logStream, logContinuation) = AsyncStream.makeStream()
    }

    /// Replaces the endpoint set used to answer requests. Safe to call while
    /// running; changes take effect on the next request.
    public func setEndpoints(_ endpoints: [MockEndpoint]) {
        lock.lock()
        self.endpoints = endpoints
        lock.unlock()
    }

    public func start(port: UInt16) {
        stop()
        guard let nwPort = NWEndpoint.Port(rawValue: port) else {
            statusContinuation.yield(.failed(reason: "Invalid port \(port)."))
            return
        }

        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true

        let listener: NWListener
        do {
            listener = try NWListener(using: parameters, on: nwPort)
        } catch {
            statusContinuation.yield(.failed(reason: String(describing: error)))
            return
        }

        self.listener = listener
        statusContinuation.yield(.starting)

        listener.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready: self?.statusContinuation.yield(.running(port: port))
            case let .failed(error): self?.statusContinuation.yield(.failed(reason: String(describing: error)))
            case .cancelled: self?.statusContinuation.yield(.stopped)
            default: break
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            self?.handle(ConnectionBox(connection))
        }
        listener.start(queue: queue)
    }

    public func stop() {
        listener?.cancel()
        listener = nil
    }

    // MARK: Connection handling

    /// Wraps a non-`Sendable` `NWConnection` so it can be captured by the
    /// `@Sendable` closures the Network and Dispatch APIs require.
    private struct ConnectionBox: @unchecked Sendable {
        let connection: NWConnection
        init(_ connection: NWConnection) { self.connection = connection }
    }

    private func handle(_ box: ConnectionBox) {
        box.connection.start(queue: queue)
        box.connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let self, let data, !data.isEmpty else {
                box.connection.cancel()
                return
            }
            respond(to: data, box: box)
        }
    }

    private func respond(to data: Data, box: ConnectionBox) {
        let request = Self.parseRequestLine(data)
        let endpoint = matchingEndpoint(method: request.method, path: request.path)
        let response = endpoint.map(Self.buildResponse) ?? Self.notFoundResponse(path: request.path)

        logContinuation.yield(MockRequestLog(
            method: request.method,
            path: request.path,
            matched: endpoint != nil,
            statusCode: response.statusCode
        ))

        let payload = response.data
        let send: @Sendable () -> Void = {
            box.connection.send(content: payload, completion: .contentProcessed { _ in
                box.connection.cancel()
            })
        }

        let delay = endpoint?.delayMilliseconds ?? 0
        if delay > 0 {
            queue.asyncAfter(deadline: .now() + .milliseconds(delay), execute: send)
        } else {
            send()
        }
    }

    private func matchingEndpoint(method: String, path: String) -> MockEndpoint? {
        lock.lock()
        let endpoints = endpoints
        lock.unlock()
        let target = Self.normalize(path)
        return endpoints.first {
            $0.isEnabled
                && $0.method.rawValue.caseInsensitiveCompare(method) == .orderedSame
                && Self.normalize($0.path) == target
        }
    }

    // MARK: Parsing & responses

    private struct ParsedRequest {
        let method: String
        let path: String
    }

    private struct HTTPResponse {
        let statusCode: Int
        let data: Data
    }

    private static func parseRequestLine(_ data: Data) -> ParsedRequest {
        let text = String(decoding: data, as: UTF8.self)
        let firstLine = text.components(separatedBy: "\r\n").first ?? ""
        let parts = firstLine.split(separator: " ")
        guard parts.count >= 2 else { return ParsedRequest(method: "", path: "/") }
        var path = String(parts[1])
        if let query = path.firstIndex(of: "?") { path = String(path[..<query]) }
        return ParsedRequest(method: String(parts[0]), path: path)
    }

    private static func normalize(_ path: String) -> String {
        var result = path.hasPrefix("/") ? path : "/" + path
        if result.count > 1, result.hasSuffix("/") { result.removeLast() }
        return result
    }

    private static func buildResponse(_ endpoint: MockEndpoint) -> HTTPResponse {
        let body: Data = switch endpoint.source {
        case .inline:
            Data(endpoint.inlineBody.utf8)
        case .file:
            (try? Data(contentsOf: URL(fileURLWithPath: endpoint.filePath)))
                ?? Data("{\"error\":\"mock file not found\"}".utf8)
        }

        var lines = ["HTTP/1.1 \(endpoint.statusCode) \(reason(endpoint.statusCode))"]
        lines.append("Content-Type: \(endpoint.contentType)")
        lines.append("Content-Length: \(body.count)")
        lines.append("Connection: close")
        lines.append("Access-Control-Allow-Origin: *")
        for header in endpoint.headers where !header.key.isEmpty {
            lines.append("\(header.key): \(header.value)")
        }

        var data = Data((lines.joined(separator: "\r\n") + "\r\n\r\n").utf8)
        data.append(body)
        return HTTPResponse(statusCode: endpoint.statusCode, data: data)
    }

    private static func notFoundResponse(path: String) -> HTTPResponse {
        let body = Data("{\"error\":\"No mock endpoint for \(path)\"}".utf8)
        let head = """
        HTTP/1.1 404 Not Found\r
        Content-Type: application/json\r
        Content-Length: \(body.count)\r
        Connection: close\r
        Access-Control-Allow-Origin: *\r
        \r

        """
        var data = Data(head.utf8)
        data.append(body)
        return HTTPResponse(statusCode: 404, data: data)
    }

    private static func reason(_ statusCode: Int) -> String {
        HTTPURLResponse.localizedString(forStatusCode: statusCode).capitalized
    }
}
