import Foundation

/// Resolves a hostname to its IPv4/IPv6 addresses using POSIX `getaddrinfo`.
///
/// Uses the system resolver directly rather than shelling out, so it works
/// without any external tool and returns de-duplicated A/AAAA records.
public enum DNSService {
    public static func lookup(host: String) async -> [DNSRecord] {
        let trimmed = host.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        return await Task.detached(priority: .userInitiated) {
            resolve(trimmed)
        }.value
    }

    private static func resolve(_ host: String) -> [DNSRecord] {
        var hints = addrinfo()
        hints.ai_family = AF_UNSPEC
        hints.ai_socktype = SOCK_STREAM

        var result: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo(host, nil, &hints, &result) == 0, let head = result else { return [] }
        defer { freeaddrinfo(result) }

        var records: [DNSRecord] = []
        var seen = Set<String>()
        var node: UnsafeMutablePointer<addrinfo>? = head

        while let current = node {
            defer { node = current.pointee.ai_next }
            guard let address = current.pointee.ai_addr else { continue }

            var buffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            let status = getnameinfo(
                address, current.pointee.ai_addrlen,
                &buffer, socklen_t(buffer.count),
                nil, 0, NI_NUMERICHOST
            )
            guard status == 0 else { continue }

            let ip = String(cString: buffer)
            guard seen.insert(ip).inserted else { continue }
            let type = current.pointee.ai_family == AF_INET6 ? "AAAA" : "A"
            records.append(DNSRecord(type: type, value: ip))
        }

        return records.sorted { $0.type == $1.type ? $0.value < $1.value : $0.type < $1.type }
    }
}
