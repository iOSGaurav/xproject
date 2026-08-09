import Observation
import SwiftUI

// MARK: - Port Scan

@MainActor
@Observable
final class PortScanStore {
    var host = "localhost"
    private(set) var results: Loadable<[PortResult]> = .idle

    func scan() async {
        results = .loading
        results = await .loaded(PortScanService.scan(host: host))
    }
}

/// Probes a host's common ports for connectivity.
struct PortScanView: View {
    @State private var store = PortScanStore()

    var body: some View {
        VStack(spacing: 0) {
            HostRunBar(host: $store.host, placeholder: "localhost", isRunning: store.results.isLoading) {
                Task { await store.scan() }
            }
            Divider()
            content
        }
        .navigationTitle("Port Scan")
    }

    @ViewBuilder
    private var content: some View {
        switch store.results {
        case .idle:
            EmptyStateView(title: "Scan Ports", systemImage: "point.3.connected.trianglepath.dotted", message: "Enter a host to check its common ports.")
        case .loading:
            ProgressView("Scanning…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            EmptyStateView(title: "Scan Failed", systemImage: "exclamationmark.triangle", message: "The host could not be scanned.")
        case let .loaded(results):
            List {
                Section {
                    ForEach(results) { result in
                        HStack {
                            Image(systemName: result.isOpen ? "circle.fill" : "circle")
                                .foregroundStyle(result.isOpen ? Palette.success : Palette.neutral)
                            Text("\(result.port)").font(Typography.code).frame(width: 60, alignment: .leading)
                            Text(result.serviceName).foregroundStyle(Palette.secondaryText)
                            Spacer()
                            Badge(result.isOpen ? "Open" : "Closed", tint: result.isOpen ? Palette.success : Palette.neutral)
                        }
                    }
                } header: {
                    Text("\(results.filter(\.isOpen).count) of \(results.count) ports open")
                }
            }
        }
    }
}

// MARK: - TLS Certificate

@MainActor
@Observable
final class CertificateStore {
    var host = "apple.com"
    private(set) var chain: Loadable<[CertificateInfo]> = .idle

    func fetch() async {
        chain = .loading
        do {
            chain = try await .loaded(CertificateService.fetch(host: host))
        } catch {
            chain = .failed((error as? any DevKitError) ?? GenericError(code: "network.tls.failed", wrapping: error))
        }
    }
}

/// Inspects a server's TLS certificate chain.
struct CertificateView: View {
    @State private var store = CertificateStore()

    var body: some View {
        VStack(spacing: 0) {
            HostRunBar(host: $store.host, isRunning: store.chain.isLoading) {
                Task { await store.fetch() }
            }
            Divider()
            content
        }
        .navigationTitle("TLS Certificate")
    }

    @ViewBuilder
    private var content: some View {
        switch store.chain {
        case .idle:
            EmptyStateView(title: "Inspect a Certificate", systemImage: "lock.shield", message: "Enter an HTTPS host to view its certificate chain.")
        case .loading:
            ProgressView("Fetching…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error):
            EmptyStateView(title: "Couldn’t Fetch Certificate", systemImage: "lock.slash", message: error.message)
        case let .loaded(chain):
            List(chain) { certificate in
                VStack(alignment: .leading, spacing: Spacing.small) {
                    HStack {
                        Text(certificate.index == 0 ? "Leaf" : "Chain #\(certificate.index)")
                            .font(Typography.caption)
                            .foregroundStyle(Palette.tertiaryText)
                        Spacer()
                        if certificate.isExpired {
                            Badge("Expired", systemImage: "xmark.circle", tint: Palette.danger)
                        } else if certificate.notValidAfter != nil {
                            Badge("Valid", systemImage: "checkmark.circle", tint: Palette.success)
                        }
                    }
                    Text(certificate.subject).font(Typography.headline)
                    if let notBefore = certificate.notValidBefore {
                        field("Issued", notBefore)
                    }
                    if let notAfter = certificate.notValidAfter {
                        field("Expires", notAfter)
                    }
                }
                .padding(.vertical, Spacing.xSmall)
            }
        }
    }

    private func field(_ label: String, _ date: Date) -> some View {
        HStack(spacing: Spacing.xSmall) {
            Text(label).font(Typography.caption).foregroundStyle(Palette.tertiaryText)
            Text(date.formatted(date: .abbreviated, time: .shortened))
                .font(Typography.footnote)
                .foregroundStyle(Palette.secondaryText)
        }
    }
}
