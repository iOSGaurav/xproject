import SwiftUI

/// The Network Tools feature: DNS, ping, port scanning, and TLS inspection in a
/// two-column layout.
public struct NetworkToolsScene: View {
    @State private var selection: NetworkTool? = .dns

    public init() {}

    public var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("Network") {
                    ForEach(NetworkTool.allCases) { tool in
                        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                            Label(tool.title, systemImage: tool.systemImage)
                            Text(tool.detail)
                                .font(Typography.caption)
                                .foregroundStyle(Palette.secondaryText)
                        }
                        .tag(tool)
                    }
                }
            }
            .navigationTitle("Network")
            .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 300)
        } detail: {
            if let selection {
                detail(for: selection)
            } else {
                EmptyStateView(title: "Choose a Tool", systemImage: "network", message: "Select a network tool from the sidebar.")
            }
        }
    }

    @ViewBuilder
    private func detail(for tool: NetworkTool) -> some View {
        switch tool {
        case .dns: DNSLookupView()
        case .ping: PingView()
        case .ports: PortScanView()
        case .certificate: CertificateView()
        }
    }
}
