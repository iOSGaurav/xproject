import Foundation

/// Runs `ping` and parses its output into a structured result.
public enum PingService {
    /// Pings `host` `count` times with a total timeout, tolerating a non-zero
    /// exit (which `ping` returns on packet loss) so the summary is still parsed.
    public static func ping(host: String, count: Int = 5) async throws -> PingResult {
        let trimmed = host.trimmingCharacters(in: .whitespaces)
        let result = try await ProcessService.run(
            executablePath: "/sbin/ping",
            arguments: ["-c", "\(count)", "-t", "5", trimmed]
        )
        return parse(result.standardOutput, host: trimmed)
    }

    static func parse(_ output: String, host: String) -> PingResult {
        var times: [Double] = []
        var transmitted = 0
        var received = 0
        var loss = 0.0
        var average: Double?

        for line in output.components(separatedBy: .newlines) {
            if let time = value(in: line, after: "time=", terminatedBy: " ") {
                times.append(time)
            }
            if line.contains("packets transmitted") {
                transmitted = firstInt(in: line, before: "packets transmitted") ?? 0
                received = firstInt(in: line, before: "packets received") ?? 0
                loss = value(in: line, after: "received, ", terminatedBy: "%") ?? 0
            }
            if line.contains("min/avg/max"), let statsPart = line.components(separatedBy: "= ").last {
                let components = statsPart.components(separatedBy: "/")
                if components.count >= 2 { average = Double(components[1]) }
            }
        }

        return PingResult(
            host: host,
            transmitted: transmitted,
            received: received,
            packetLossPercent: loss,
            averageMilliseconds: average,
            times: times,
            rawOutput: output.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private static func value(in line: String, after prefix: String, terminatedBy terminator: String) -> Double? {
        guard let range = line.range(of: prefix) else { return nil }
        let rest = line[range.upperBound...]
        let token = rest.components(separatedBy: terminator).first ?? ""
        return Double(token.trimmingCharacters(in: .whitespaces))
    }

    private static func firstInt(in line: String, before marker: String) -> Int? {
        guard let range = line.range(of: marker) else { return nil }
        let before = line[..<range.lowerBound]
        let token = before.components(separatedBy: .whitespaces).last(where: { !$0.isEmpty }) ?? ""
        return Int(token)
    }
}
