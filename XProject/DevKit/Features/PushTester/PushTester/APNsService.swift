import Foundation

/// Sends a token-based push to a physical device through the APNs HTTP/2 API.
public enum APNsService {
    public enum PushError: DevKitError {
        case missingDeviceToken
        case transportFailed(String)
        case invalidResponse

        public var code: String {
            switch self {
            case .missingDeviceToken: "push.apns.missingToken"
            case .transportFailed: "push.apns.transportFailed"
            case .invalidResponse: "push.apns.invalidResponse"
            }
        }

        public var message: String {
            switch self {
            case .missingDeviceToken: "Enter the 64-character device token to push to."
            case .transportFailed: "The request to APNs could not be completed."
            case .invalidResponse: "APNs returned an unexpected response."
            }
        }

        public var underlyingDescription: String? {
            switch self {
            case let .transportFailed(reason): reason
            case .missingDeviceToken, .invalidResponse: nil
            }
        }
    }

    public static func send(
        payloadData: Data,
        pushType: String,
        config: APNsDeviceConfig,
        keyPEM: String
    ) async throws -> PushResult {
        let token = config.deviceToken.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else { throw PushError.missingDeviceToken }

        let jwt = try APNsJWT.make(keyPEM: keyPEM, keyID: config.keyID, teamID: config.teamID)

        guard let url = URL(string: "https://\(config.environment.host)/3/device/\(token)") else {
            throw PushError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = payloadData
        request.setValue("bearer \(jwt)", forHTTPHeaderField: "authorization")
        request.setValue(config.bundleID, forHTTPHeaderField: "apns-topic")
        request.setValue(pushType, forHTTPHeaderField: "apns-push-type")
        request.setValue(pushType == "background" ? "5" : "10", forHTTPHeaderField: "apns-priority")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw PushError.transportFailed(String(describing: error))
        }

        guard let http = response as? HTTPURLResponse else { throw PushError.invalidResponse }
        let apnsID = http.value(forHTTPHeaderField: "apns-id")

        if http.statusCode == 200 {
            return PushResult(isSuccess: true, statusCode: 200, message: "Delivered to APNs.", apnsID: apnsID)
        }

        let reason = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["reason"] as? String
        return PushResult(
            isSuccess: false,
            statusCode: http.statusCode,
            message: reason ?? "APNs returned HTTP \(http.statusCode).",
            apnsID: apnsID
        )
    }
}
