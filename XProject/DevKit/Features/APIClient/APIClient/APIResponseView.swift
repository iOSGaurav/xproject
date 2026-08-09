import SwiftUI

/// Displays the result of a request: a status bar above the body or headers.
struct APIResponseView: View {
    let state: Loadable<APIResponse>
    @State private var tab: ResponseTab = .body
    @State private var prettyPrint = true

    private enum ResponseTab: String, CaseIterable, Identifiable {
        case body = "Body"
        case headers = "Headers"
        var id: String { rawValue }
    }

    var body: some View {
        switch state {
        case .idle:
            EmptyStateView(title: "No Response Yet", systemImage: "arrow.down.circle", message: "Send a request to see the response here.")
        case .loading:
            ProgressView("Sending…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error):
            EmptyStateView(title: "Request Failed", systemImage: "wifi.exclamationmark", message: error.message)
        case let .loaded(response):
            loaded(response)
        }
    }

    private func loaded(_ response: APIResponse) -> some View {
        VStack(spacing: 0) {
            statusBar(response)
            Divider()
            Picker("Section", selection: $tab) {
                ForEach(ResponseTab.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(Spacing.small)
            Divider()
            switch tab {
            case .body: body(response)
            case .headers: headers(response)
            }
        }
    }

    private func statusBar(_ response: APIResponse) -> some View {
        HStack(spacing: Spacing.medium) {
            Text("\(response.statusCode)")
                .font(Typography.headline.monospacedDigit())
                .foregroundStyle(.white)
                .padding(.horizontal, Spacing.small)
                .padding(.vertical, Spacing.xxSmall)
                .background(statusColor(response.statusCode), in: .rect(cornerRadius: Radius.small))
            Text(response.statusText).foregroundStyle(Palette.secondaryText)
            Spacer()
            Label(String(format: "%.0f ms", response.durationMilliseconds), systemImage: "clock")
            Label(ByteCountFormatter.string(fromByteCount: Int64(response.sizeBytes), countStyle: .file), systemImage: "arrow.down.doc")
        }
        .font(Typography.footnote)
        .foregroundStyle(Palette.secondaryText)
        .padding(Spacing.medium)
    }

    @ViewBuilder
    private func body(_ response: APIResponse) -> some View {
        VStack(spacing: 0) {
            if response.isJSON {
                HStack {
                    Toggle("Pretty-print", isOn: $prettyPrint).toggleStyle(.checkbox)
                    Spacer()
                    Button("Copy", systemImage: "doc.on.doc") {
                        Clipboard.copy(prettyPrint ? response.prettyBody : response.rawBody)
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.horizontal, Spacing.medium)
                .padding(.top, Spacing.small)
            }
            ScrollView([.vertical, .horizontal]) {
                Text(response.isJSON && prettyPrint ? response.prettyBody : response.rawBody)
                    .font(Typography.code)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.medium)
            }
        }
    }

    private func headers(_ response: APIResponse) -> some View {
        List(response.headers) { header in
            HStack(alignment: .top, spacing: Spacing.medium) {
                Text(header.name)
                    .font(Typography.code)
                    .foregroundStyle(Palette.primaryText)
                    .frame(width: 200, alignment: .leading)
                Text(header.value)
                    .font(Typography.codeSmall)
                    .foregroundStyle(Palette.secondaryText)
                    .textSelection(.enabled)
            }
        }
    }

    private func statusColor(_ code: Int) -> Color {
        switch code {
        case 200 ..< 300: Palette.success
        case 300 ..< 400: Palette.info
        case 400 ..< 500: Palette.warning
        case 500...: Palette.danger
        default: Palette.neutral
        }
    }
}
