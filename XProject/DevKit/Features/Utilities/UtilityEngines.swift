import Foundation
import CryptoKit
import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins

// MARK: - Hashing

/// Cryptographic and legacy hash algorithms offered by the Hash tool.
enum HashAlgorithm: String, CaseIterable, Identifiable {
    case md5, sha1, sha256, sha384, sha512

    var id: String { rawValue }
    var title: String { rawValue.uppercased() }

    func hash(_ text: String) -> String {
        let data = Data(text.utf8)
        switch self {
        case .md5: return Insecure.MD5.hash(data: data).hexString
        case .sha1: return Insecure.SHA1.hash(data: data).hexString
        case .sha256: return SHA256.hash(data: data).hexString
        case .sha384: return SHA384.hash(data: data).hexString
        case .sha512: return SHA512.hash(data: data).hexString
        }
    }
}

private extension Sequence where Element == UInt8 {
    var hexString: String {
        map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Base64

enum Base64Codec {
    static func encode(_ text: String) -> String {
        Data(text.utf8).base64EncodedString()
    }

    static func decode(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = Data(base64Encoded: trimmed) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - UUID

enum UUIDFactory {
    static func generate(count: Int, uppercase: Bool, hyphenated: Bool) -> [String] {
        (0..<max(1, count)).map { _ in
            var value = UUID().uuidString
            if !hyphenated { value = value.replacingOccurrences(of: "-", with: "") }
            return uppercase ? value.uppercased() : value.lowercased()
        }
    }
}

// MARK: - JWT

struct DecodedJWT: Equatable {
    let header: String
    let payload: String
    let signature: String
}

enum JWTDecoder {
    static func decode(_ token: String) -> DecodedJWT? {
        let parts = token
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        guard let header = decodeSegment(parts[0]), let payload = decodeSegment(parts[1]) else {
            return nil
        }
        return DecodedJWT(header: header, payload: payload, signature: String(parts[2]))
    }

    private static func decodeSegment(_ segment: Substring) -> String? {
        var base64 = segment
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while base64.count % 4 != 0 { base64 += "=" }

        guard let data = Data(base64Encoded: base64) else { return nil }
        if let object = try? JSONSerialization.jsonObject(with: data),
           let pretty = try? JSONSerialization.data(
               withJSONObject: object,
               options: [.prettyPrinted, .sortedKeys]
           ),
           let string = String(data: pretty, encoding: .utf8) {
            return string
        }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - Password

struct PasswordOptions: Equatable {
    var length: Int = 20
    var lowercase = true
    var uppercase = true
    var digits = true
    var symbols = true
}

enum PasswordGenerator {
    static func generate(_ options: PasswordOptions) -> String {
        var pool = ""
        if options.lowercase { pool += "abcdefghijklmnopqrstuvwxyz" }
        if options.uppercase { pool += "ABCDEFGHIJKLMNOPQRSTUVWXYZ" }
        if options.digits { pool += "0123456789" }
        if options.symbols { pool += "!@#$%^&*()-_=+[]{};:,.<>?" }

        let characters = Array(pool)
        guard !characters.isEmpty else { return "" }

        var generator = SystemRandomNumberGenerator()
        return String((0..<max(1, options.length)).map { _ in
            characters[Int.random(in: 0..<characters.count, using: &generator)]
        })
    }
}

// MARK: - QR code

enum QRCodeGenerator {
    static func image(for text: String, scale: CGFloat = 12) -> NSImage? {
        guard !text.isEmpty else { return nil }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }

        let scaled = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return NSImage(
            cgImage: cgImage,
            size: NSSize(width: scaled.extent.width, height: scaled.extent.height)
        )
    }
}

// MARK: - Clipboard

@MainActor
enum Clipboard {
    static func copy(_ string: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(string, forType: .string)
    }
}
