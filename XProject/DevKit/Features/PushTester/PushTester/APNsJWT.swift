import CryptoKit
import Foundation

/// Builds the ES256-signed JWT that authenticates token-based APNs requests.
///
/// APNs accepts a short-lived JWT signed with the `.p8` key (an EC P-256 private
/// key) using ES256. The signature's raw `r‖s` representation from CryptoKit is
/// exactly the 64-byte form JWS ES256 requires.
public enum APNsJWT {
    public enum JWTError: DevKitError {
        case invalidKey(String)

        public var code: String { "push.apns.invalidKey" }
        public var message: String { "The .p8 authentication key could not be read." }
        public var underlyingDescription: String? {
            switch self { case let .invalidKey(reason): reason }
        }
    }

    public static func make(keyPEM: String, keyID: String, teamID: String) throws -> String {
        let privateKey: P256.Signing.PrivateKey
        do {
            privateKey = try P256.Signing.PrivateKey(pemRepresentation: keyPEM)
        } catch {
            throw JWTError.invalidKey(String(describing: error))
        }

        let header = try encode(["alg": "ES256", "typ": "JWT", "kid": keyID])
        let claims = try encode(["iss": teamID, "iat": Int(Date().timeIntervalSince1970)])
        let signingInput = "\(header).\(claims)"

        let signature = try privateKey.signature(for: Data(signingInput.utf8))
        return "\(signingInput).\(base64URL(signature.rawRepresentation))"
    }

    private static func encode(_ object: [String: Any]) throws -> String {
        let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        return base64URL(data)
    }

    private static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
