import Foundation
import Network

/// A local HTTP/1.1 mock server built on the Network framework.
///
/// Matches requests by method, path pattern (`:params` and `*` wildcard), and
/// optional query/header rules; selects a response by the endpoint's strategy;
/// renders `{{token}}` placeholders; and answers with the result. Unmatched
/// requests are answered 404, or forwarded to an upstream when proxying is on
/// (optionally recording the response as a new endpoint). `@unchecked Sendable`:
/// mutable state is lock-guarded or confined to the network queue, and events
/// reach the main-actor store via `AsyncStream`s.
public final class MockHTTPServer: @unchecked Sendable {
    public let statusStream: AsyncStream<MockServerStatus>
    public let logStream: AsyncStream<MockRequestLog>
    public let recordStream: AsyncStream<MockEndpoint>

    private let statusContinuation: AsyncStream<MockServerStatus>.Continuation
    private let logContinuation: AsyncStream<MockRequestLog>.Continuation
    private let recordContinuation: AsyncStream<MockEndpoint>.Continuation

    private let queue = DispatchQueue(label: "dev.devkit.mockserver", attributes: .concurrent)
    private let lock = NSLock()
    private var endpoints: [MockEndpoint] = []
    private var proxy = MockProxyConfig()
    private var sequentialCounters: [UUID: Int] = [:]
    private var listener: NWListener?

    public init() {
        (statusStream, statusContinuation) = AsyncStream.makeStream()
        (logStream, logContinuation) = AsyncStream.makeStream()
        (recordStream, recordContinuation) = AsyncStream.makeStream()
    }

    public func setEndpoints(_ endpoints: [MockEndpoint]) {
        lock.lock(); self.endpoints = endpoints; lock.unlock()
    }

    public func setProxy(_ proxy: MockProxyConfig) {
        lock.lock(); self.proxy = proxy; lock.unlock()
    }

    // MARK: Lifecycle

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

    /// Wraps a non-`Sendable` `NWConnection` for capture in `@Sendable` closures.
    private struct ConnectionBox: @unchecked Sendable {
        let connection: NWConnection
        init(_ connection: NWConnection) { self.connection = connection }
    }

    private func handle(_ box: ConnectionBox) {
        box.connection.start(queue: queue)
        box.connection.receive(minimumIncompleteLength: 1, maximumLength: 1_048_576) { [weak self] data, _, _, _ in
            guard let self, let data, !data.isEmpty else {
                box.connection.cancel()
                return
            }
            route(data: data, box: box)
        }
    }

    private func route(data: Data, box: ConnectionBox) {
        let request = RouteMatcher.parse(data)

        if let (endpoint, params) = match(request) {
            let resolved = resolveResponse(endpoint: endpoint, params: params, request: request)
            log(request, outcome: .matched, status: resolved.statusCode, responseBody: resolved.bodyPreview)
            send(resolved.data, box: box, delayMilliseconds: endpoint.delayMilliseconds)
            return
        }

        if request.method.caseInsensitiveCompare("OPTIONS") == .orderedSame {
            log(request, outcome: .matched, status: 204, responseBody: "")
            send(Self.corsPreflight(), box: box, delayMilliseconds: 0)
            return
        }

        let proxy = currentProxy()
        if proxy.isEnabled, !proxy.upstreamBaseURL.trimmingCharacters(in: .whitespaces).isEmpty {
            let request2 = request
            Task { [weak self] in await self?.forward(request2, proxy: proxy, box: box) }
            return
        }

        log(request, outcome: .unmatched, status: 404, responseBody: "")
        send(Self.notFound(path: request.path), box: box, delayMilliseconds: 0)
    }

    // MARK: Matching & selection

    private func match(_ request: ParsedMockRequest) -> (MockEndpoint, [String: String])? {
        lock.lock()
        let endpoints = endpoints
        lock.unlock()

        for endpoint in endpoints where endpoint.isEnabled {
            guard endpoint.method.rawValue.caseInsensitiveCompare(request.method) == .orderedSame else { continue }
            guard let params = RouteMatcher.matchPath(pattern: endpoint.path, path: request.path) else { continue }
            guard RouteMatcher.rulesSatisfied(endpoint.matchRules, request: request) else { continue }
            return (endpoint, params)
        }
        return nil
    }

    private struct ResolvedResponse {
        let statusCode: Int
        let data: Data
        let bodyPreview: String
    }

    private func resolveResponse(
        endpoint: MockEndpoint,
        params: [String: String],
        request: ParsedMockRequest
    ) -> ResolvedResponse {
        let response = selectResponse(for: endpoint)

        var bodyString: String
        switch response.source {
        case .inline:
            bodyString = response.inlineBody
        case .file:
            let data = (try? Data(contentsOf: URL(fileURLWithPath: response.filePath)))
                ?? Data("{\"error\":\"mock file not found\"}".utf8)
            bodyString = String(decoding: data, as: UTF8.self)
        }

        if MockTemplateEngine.containsTokens(bodyString) {
            let context = MockTemplateEngine.Context(params: params, query: request.query, headers: request.headers)
            bodyString = MockTemplateEngine.render(bodyString, context: context)
        }

        let body = Data(bodyString.utf8)
        let data = Self.rawResponse(
            statusCode: response.statusCode,
            contentType: response.contentType,
            extraHeaders: response.headers.filter { !$0.key.isEmpty }.map { ($0.key, $0.value) },
            body: body
        )
        return ResolvedResponse(statusCode: response.statusCode, data: data, bodyPreview: Self.preview(bodyString))
    }

    private func selectResponse(for endpoint: MockEndpoint) -> MockResponse {
        let responses = endpoint.responses
        guard responses.count > 1 else { return responses.first ?? MockResponse() }

        switch endpoint.strategy {
        case .first:
            return responses[0]
        case .random:
            return responses.randomElement() ?? responses[0]
        case .weighted:
            let total = responses.reduce(0) { $0 + max($1.weight, 0) }
            guard total > 0 else { return responses[0] }
            var roll = Int.random(in: 0 ..< total)
            for response in responses {
                roll -= max(response.weight, 0)
                if roll < 0 { return response }
            }
            return responses[0]
        case .sequential:
            lock.lock()
            let index = sequentialCounters[endpoint.id, default: 0] % responses.count
            sequentialCounters[endpoint.id] = index + 1
            lock.unlock()
            return responses[index]
        }
    }

    // MARK: Proxy

    private func forward(_ request: ParsedMockRequest, proxy: MockProxyConfig, box: ConnectionBox) async {
        let base = proxy.upstreamBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: " /"))
        let target = "https://\(base.replacingOccurrences(of: "https://", with: "").replacingOccurrences(of: "http://", with: ""))\(request.path)"
        let full = request.queryString.isEmpty ? target : "\(target)?\(request.queryString)"

        guard let url = URL(string: full) else {
            log(request, outcome: .unmatched, status: 502, responseBody: "")
            send(Self.notFound(path: request.path), box: box, delayMilliseconds: 0)
            return
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = request.method
        for (key, value) in request.headers where !["host", "content-length"].contains(key.lowercased()) {
            urlRequest.setValue(value, forHTTPHeaderField: key)
        }
        if !request.body.isEmpty { urlRequest.httpBody = Data(request.body.utf8) }

        do {
            let (data, response) = try await URLSession.shared.data(for: urlRequest)
            let http = response as? HTTPURLResponse
            let status = http?.statusCode ?? 200
            let contentType = http?.value(forHTTPHeaderField: "Content-Type") ?? "application/octet-stream"

            send(Self.rawResponse(statusCode: status, contentType: contentType, extraHeaders: [], body: data), box: box, delayMilliseconds: 0)
            log(request, outcome: .proxied, status: status, responseBody: Self.preview(String(decoding: data, as: UTF8.self)))

            if proxy.recordResponses {
                recordContinuation.yield(Self.recordedEndpoint(request: request, status: status, contentType: contentType, body: data))
            }
        } catch {
            log(request, outcome: .unmatched, status: 502, responseBody: String(describing: error))
            send(Self.badGateway(), box: box, delayMilliseconds: 0)
        }
    }

    private static func recordedEndpoint(request: ParsedMockRequest, status: Int, contentType: String, body: Data) -> MockEndpoint {
        MockEndpoint(
            name: "Recorded \(request.path)",
            method: HTTPMethod(rawValue: request.method.uppercased()) ?? .get,
            path: request.path,
            responses: [MockResponse(
                statusCode: status,
                contentType: contentType,
                source: .inline,
                inlineBody: String(decoding: body, as: UTF8.self)
            )]
        )
    }

    // MARK: Sending

    private func send(_ data: Data, box: ConnectionBox, delayMilliseconds: Int) {
        let payload = data
        let action: @Sendable () -> Void = {
            box.connection.send(content: payload, completion: .contentProcessed { _ in box.connection.cancel() })
        }
        if delayMilliseconds > 0 {
            queue.asyncAfter(deadline: .now() + .milliseconds(delayMilliseconds), execute: action)
        } else {
            action()
        }
    }

    private func currentProxy() -> MockProxyConfig {
        lock.lock(); defer { lock.unlock() }
        return proxy
    }

    private func log(_ request: ParsedMockRequest, outcome: MockRequestOutcome, status: Int, responseBody: String) {
        logContinuation.yield(MockRequestLog(
            method: request.method,
            path: request.path,
            query: request.queryString,
            outcome: outcome,
            statusCode: status,
            requestHeaders: request.headers,
            requestBody: Self.preview(request.body),
            responseBody: responseBody
        ))
    }

    // MARK: Raw HTTP

    private static let corsHeaders = [
        "Access-Control-Allow-Origin: *",
        "Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS",
        "Access-Control-Allow-Headers: *",
    ]

    private static func rawResponse(statusCode: Int, contentType: String, extraHeaders: [(String, String)], body: Data) -> Data {
        var lines = ["HTTP/1.1 \(statusCode) \(reason(statusCode))"]
        lines.append("Content-Type: \(contentType)")
        lines.append("Content-Length: \(body.count)")
        lines.append("Connection: close")
        lines.append(contentsOf: corsHeaders)
        for (key, value) in extraHeaders {
            lines.append("\(key): \(value)")
        }

        var data = Data((lines.joined(separator: "\r\n") + "\r\n\r\n").utf8)
        data.append(body)
        return data
    }

    private static func corsPreflight() -> Data {
        let lines = ["HTTP/1.1 204 No Content", "Content-Length: 0", "Connection: close"] + corsHeaders
        return Data((lines.joined(separator: "\r\n") + "\r\n\r\n").utf8)
    }

    private static func notFound(path: String) -> Data {
        rawResponse(
            statusCode: 404,
            contentType: "application/json",
            extraHeaders: [],
            body: Data("{\"error\":\"No mock endpoint for \(path)\"}".utf8)
        )
    }

    private static func badGateway() -> Data {
        rawResponse(
            statusCode: 502,
            contentType: "application/json",
            extraHeaders: [],
            body: Data("{\"error\":\"Upstream request failed\"}".utf8)
        )
    }

    private static func reason(_ statusCode: Int) -> String {
        HTTPURLResponse.localizedString(forStatusCode: statusCode).capitalized
    }

    private static func preview(_ string: String, limit: Int = 4000) -> String {
        string.count > limit ? String(string.prefix(limit)) + "…" : string
    }
}
