import Foundation
import Observation

/// The observable state and behavior of the REST API client.
///
/// Holds the editable request, environment variables, the last response, and a
/// session history. It builds a value-typed ``HTTPRequest`` — substituting
/// `{{variables}}` into the URL, headers, query, and body — and dispatches it
/// through the shared ``HTTPClient``, timing the round trip.
@MainActor
@Observable
public final class APIClientStore {
    // Request draft
    public var method: HTTPMethod = .get
    public var urlText = ""
    public var headers: [KeyValueItem] = [KeyValueItem()]
    public var queryParams: [KeyValueItem] = [KeyValueItem()]
    public var bodyKind: HTTPBodyKind = .none
    public var bodyText = ""

    // Environment & results
    public var variables: [APIVariable] = []
    public private(set) var response: Loadable<APIResponse> = .idle
    public private(set) var history: [APIHistoryEntry] = []

    private let client: any HTTPClient
    private let logger = DevKitLogger(category: .network)
    private static let historyLimit = 30

    public init(client: any HTTPClient = URLSessionHTTPClient()) {
        self.client = client
    }

    public var canSend: Bool {
        !urlText.trimmingCharacters(in: .whitespaces).isEmpty && !response.isLoading
    }

    // MARK: Sending

    public func send() async {
        let resolvedURLString = substitute(urlText).trimmingCharacters(in: .whitespaces)
        guard var components = URLComponents(string: resolvedURLString), components.scheme != nil else {
            response = .failed(GenericError(
                code: "api.url.invalid",
                message: "Enter a valid absolute URL, including http:// or https://."
            ))
            return
        }

        let queryItems = queryParams
            .filter { $0.isEnabled && !$0.key.isEmpty }
            .map { URLQueryItem(name: substitute($0.key), value: substitute($0.value)) }
        if !queryItems.isEmpty {
            components.queryItems = (components.queryItems ?? []) + queryItems
        }

        guard let url = components.url else {
            response = .failed(GenericError(code: "api.url.invalid", message: "The URL could not be constructed."))
            return
        }

        var headerDict: [String: String] = [:]
        for header in headers where header.isEnabled && !header.key.isEmpty {
            headerDict[substitute(header.key)] = substitute(header.value)
        }

        var bodyData: Data?
        if bodyKind != .none, method != .get, method != .head, !bodyText.isEmpty {
            bodyData = Data(substitute(bodyText).utf8)
            if bodyKind == .json, headerDict.keys.first(where: { $0.caseInsensitiveCompare("Content-Type") == .orderedSame }) == nil {
                headerDict["Content-Type"] = "application/json"
            }
        }

        let request = HTTPRequest(url: url, method: method, headers: headerDict, body: bodyData)
        response = .loading
        let start = Date()
        do {
            let httpResponse = try await client.send(request)
            let duration = Date().timeIntervalSince(start) * 1000
            response = .loaded(APIResponse(from: httpResponse, durationMilliseconds: duration))
            recordHistory(url: url.absoluteString, status: httpResponse.statusCode)
        } catch {
            response = .failed((error as? any DevKitError) ?? GenericError(code: "api.send.failed", wrapping: error))
            recordHistory(url: url.absoluteString, status: 0)
        }
    }

    // MARK: History

    public func loadFromHistory(_ entry: APIHistoryEntry) {
        method = entry.method
        urlText = entry.url
        response = .idle
    }

    public func clearHistory() {
        history.removeAll()
    }

    private func recordHistory(url: String, status: Int) {
        history.insert(APIHistoryEntry(method: method, url: url, statusCode: status), at: 0)
        if history.count > Self.historyLimit {
            history.removeLast(history.count - Self.historyLimit)
        }
    }

    // MARK: Row helpers

    public func addHeader() { headers.append(KeyValueItem()) }
    public func removeHeader(_ item: KeyValueItem) { headers.removeAll { $0.id == item.id } }
    public func addQueryParam() { queryParams.append(KeyValueItem()) }
    public func removeQueryParam(_ item: KeyValueItem) { queryParams.removeAll { $0.id == item.id } }
    public func addVariable() { variables.append(APIVariable()) }
    public func removeVariable(_ item: APIVariable) { variables.removeAll { $0.id == item.id } }

    private func substitute(_ text: String) -> String {
        var result = text
        for variable in variables where !variable.key.isEmpty {
            result = result.replacingOccurrences(of: "{{\(variable.key)}}", with: variable.value)
        }
        return result
    }
}
