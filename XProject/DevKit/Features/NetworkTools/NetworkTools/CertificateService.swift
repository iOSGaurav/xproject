import Foundation
import Security

/// Fetches and summarizes a server's TLS certificate chain.
///
/// Rather than parse `openssl` output, it makes an HTTPS request with a delegate
/// that captures the server trust during the TLS challenge, then reads each
/// certificate's subject and validity through the Security framework.
public enum CertificateService {
    public enum CertificateError: DevKitError {
        case invalidHost
        case noCertificates

        public var code: String {
            switch self {
            case .invalidHost: "network.tls.invalidHost"
            case .noCertificates: "network.tls.noCertificates"
            }
        }

        public var message: String {
            switch self {
            case .invalidHost: "Enter a valid host name, e.g. example.com."
            case .noCertificates: "No certificate was presented. Check the host and that it serves HTTPS."
            }
        }
    }

    public static func fetch(host: String) async throws -> [CertificateInfo] {
        let cleaned = host
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
            .components(separatedBy: "/").first ?? ""
        guard !cleaned.isEmpty, let url = URL(string: "https://\(cleaned)") else {
            throw CertificateError.invalidHost
        }

        let delegate = TrustDelegate()
        let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }

        // The request may fail (untrusted cert, non-2xx), but the trust is
        // captured during the challenge either way.
        _ = try? await session.data(from: url)

        let certificates = delegate.capturedCertificates()
        guard !certificates.isEmpty else { throw CertificateError.noCertificates }
        return certificates.enumerated().map { makeInfo($0.element, index: $0.offset) }
    }

    private static func makeInfo(_ certificate: SecCertificate, index: Int) -> CertificateInfo {
        let subject = (SecCertificateCopySubjectSummary(certificate) as String?) ?? "Certificate \(index + 1)"
        let keys = [kSecOIDX509V1ValidityNotBefore, kSecOIDX509V1ValidityNotAfter] as CFArray
        let values = SecCertificateCopyValues(certificate, keys, nil) as? [CFString: Any]
        return CertificateInfo(
            index: index,
            subject: subject,
            notValidBefore: date(from: values, key: kSecOIDX509V1ValidityNotBefore),
            notValidAfter: date(from: values, key: kSecOIDX509V1ValidityNotAfter)
        )
    }

    private static func date(from values: [CFString: Any]?, key: CFString) -> Date? {
        guard let entry = values?[key] as? [CFString: Any],
              let interval = entry[kSecPropertyKeyValue] as? Double else { return nil }
        return Date(timeIntervalSinceReferenceDate: interval)
    }

    /// Captures the server trust's certificate chain during the TLS challenge.
    private final class TrustDelegate: NSObject, URLSessionDelegate, @unchecked Sendable {
        private let lock = NSLock()
        private var certificates: [SecCertificate] = []

        func urlSession(
            _: URLSession,
            didReceive challenge: URLAuthenticationChallenge,
            completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
        ) {
            if let trust = challenge.protectionSpace.serverTrust {
                let chain = (SecTrustCopyCertificateChain(trust) as? [SecCertificate]) ?? []
                lock.lock()
                certificates = chain
                lock.unlock()
            }
            completionHandler(.performDefaultHandling, nil)
        }

        func capturedCertificates() -> [SecCertificate] {
            lock.lock()
            defer { lock.unlock() }
            return certificates
        }
    }
}
