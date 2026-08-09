import Foundation

/// Checks a host's common TCP ports for connectivity.
///
/// Each port is probed with a non-blocking `connect` bounded by `poll`, so an
/// unreachable port fails fast instead of hanging. Probes run concurrently in a
/// task group; the raw socket work happens on detached tasks.
public enum PortScanService {
    /// Common service ports worth probing.
    public static let commonPorts: [(port: UInt16, name: String)] = [
        (22, "SSH"), (25, "SMTP"), (53, "DNS"), (80, "HTTP"), (110, "POP3"),
        (143, "IMAP"), (443, "HTTPS"), (3000, "Dev"), (3306, "MySQL"),
        (5432, "PostgreSQL"), (5900, "VNC"), (6379, "Redis"), (8080, "HTTP-alt"),
        (8443, "HTTPS-alt"), (27017, "MongoDB"),
    ]

    public static func scan(
        host: String,
        ports: [(port: UInt16, name: String)] = commonPorts,
        timeoutMilliseconds: Int32 = 1200
    ) async -> [PortResult] {
        let trimmed = host.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }

        return await withTaskGroup(of: PortResult.self) { group in
            for entry in ports {
                group.addTask {
                    let isOpen = await Task.detached(priority: .userInitiated) {
                        probe(host: trimmed, port: entry.port, timeoutMilliseconds: timeoutMilliseconds)
                    }.value
                    return PortResult(port: entry.port, serviceName: entry.name, isOpen: isOpen)
                }
            }
            var results: [PortResult] = []
            for await result in group {
                results.append(result)
            }
            return results.sorted { $0.port < $1.port }
        }
    }

    /// A single non-blocking connect probe. Returns `true` if the TCP handshake
    /// completes within the timeout.
    private static func probe(host: String, port: UInt16, timeoutMilliseconds: Int32) -> Bool {
        var hints = addrinfo()
        hints.ai_family = AF_UNSPEC
        hints.ai_socktype = SOCK_STREAM

        var info: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo(host, String(port), &hints, &info) == 0, let address = info else { return false }
        defer { freeaddrinfo(info) }

        let handle = socket(address.pointee.ai_family, address.pointee.ai_socktype, address.pointee.ai_protocol)
        guard handle >= 0 else { return false }
        defer { close(handle) }

        let flags = fcntl(handle, F_GETFL, 0)
        _ = fcntl(handle, F_SETFL, flags | O_NONBLOCK)

        let connectResult = connect(handle, address.pointee.ai_addr, address.pointee.ai_addrlen)
        if connectResult == 0 { return true }
        guard errno == EINPROGRESS else { return false }

        var pollDescriptor = pollfd(fd: handle, events: Int16(POLLOUT), revents: 0)
        guard poll(&pollDescriptor, 1, timeoutMilliseconds) > 0 else { return false }

        var socketError: Int32 = 0
        var length = socklen_t(MemoryLayout<Int32>.size)
        guard getsockopt(handle, SOL_SOCKET, SO_ERROR, &socketError, &length) == 0 else { return false }
        return socketError == 0
    }
}
