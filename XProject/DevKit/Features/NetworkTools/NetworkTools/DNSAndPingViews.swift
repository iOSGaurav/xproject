import Observation
import SwiftUI

// MARK: - DNS

@MainActor
@Observable
final class DNSStore {
    var host = "apple.com"
    private(set) var records: Loadable<[DNSRecord]> = .idle

    func lookup() async {
        records = .loading
        records = await .loaded(DNSService.lookup(host: host))
    }
}

/// Resolves a hostname to its A/AAAA records.
struct DNSLookupView: View {
    @State private var store = DNSStore()

    var body: some View {
        VStack(spacing: 0) {
            HostRunBar(host: $store.host, isRunning: store.records.isLoading) {
                Task { await store.lookup() }
            }
            Divider()
            content
        }
        .navigationTitle("DNS Lookup")
    }

    @ViewBuilder
    private var content: some View {
        switch store.records {
        case .idle:
            EmptyStateView(title: "Resolve a Host", systemImage: "globe", message: "Enter a hostname to see its IP addresses.")
        case .loading:
            ProgressView("Resolving…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            EmptyStateView(title: "Lookup Failed", systemImage: "globe", message: "The host could not be resolved.")
        case let .loaded(records):
            if records.isEmpty {
                EmptyStateView(title: "No Records", systemImage: "globe.badge.chevron.backward", message: "No addresses resolved for “\(store.host)”.")
            } else {
                List(records) { record in
                    HStack {
                        Badge(record.type, tint: record.type == "AAAA" ? Palette.info : Palette.accent)
                        Text(record.value).font(Typography.code).textSelection(.enabled)
                        Spacer()
                    }
                }
            }
        }
    }
}

// MARK: - Ping

@MainActor
@Observable
final class PingStore {
    var host = "apple.com"
    private(set) var result: Loadable<PingResult> = .idle

    func run() async {
        result = .loading
        do {
            result = try await .loaded(PingService.ping(host: host))
        } catch {
            result = .failed((error as? any DevKitError) ?? GenericError(code: "network.ping.failed", wrapping: error))
        }
    }
}

/// Measures round-trip latency to a host.
struct PingView: View {
    @State private var store = PingStore()

    var body: some View {
        VStack(spacing: 0) {
            HostRunBar(host: $store.host, isRunning: store.result.isLoading) {
                Task { await store.run() }
            }
            Divider()
            content
        }
        .navigationTitle("Ping")
    }

    @ViewBuilder
    private var content: some View {
        switch store.result {
        case .idle:
            EmptyStateView(title: "Ping a Host", systemImage: "wave.3.right", message: "Enter a hostname to measure latency.")
        case .loading:
            ProgressView("Pinging…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error):
            EmptyStateView(title: "Ping Failed", systemImage: "wave.3.right", message: error.message)
        case let .loaded(result):
            resultView(result)
        }
    }

    private func resultView(_ result: PingResult) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                HStack(spacing: Spacing.xLarge) {
                    stat("Avg", result.averageMilliseconds.map { String(format: "%.1f ms", $0) } ?? "—")
                    stat("Loss", String(format: "%.0f%%", result.packetLossPercent))
                    stat("Received", "\(result.received)/\(result.transmitted)")
                }
                if !result.times.isEmpty {
                    SectionHeader("Round Trips")
                    ForEach(Array(result.times.enumerated()), id: \.offset) { index, time in
                        HStack {
                            Text("#\(index + 1)").foregroundStyle(Palette.tertiaryText)
                            Spacer()
                            Text(String(format: "%.2f ms", time)).font(Typography.code)
                        }
                    }
                }
                SectionHeader("Raw Output")
                Text(result.rawOutput)
                    .font(Typography.codeSmall)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Spacing.xLarge)
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(value).font(.system(.title2, design: .rounded).weight(.semibold))
            Text(label).font(Typography.caption).foregroundStyle(Palette.secondaryText)
        }
    }
}
