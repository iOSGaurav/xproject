import SwiftUI

/// The Mock Server feature: define richly-matched endpoints with templated,
/// file-backed responses, run a local HTTP server, and inspect traffic.
public struct MockServerScene: View {
    /// Owned by the app composition root so the running server and its request
    /// log persist across section navigation.
    private let store: MockEndpointStore
    @State private var selectedLog: MockRequestLog?
    @State private var showProxy = false

    public init(store: MockEndpointStore) {
        self.store = store
    }

    public var body: some View {
        @Bindable var store = store

        VStack(spacing: 0) {
            MockServerBar(store: store, showProxy: $showProxy)
            Divider()
            HSplitView {
                MockEndpointList(store: store)
                    .frame(minWidth: 240, maxWidth: 340)
                VSplitView {
                    editor(store).frame(minHeight: 320)
                    MockRequestLogView(store: store, selected: $selectedLog).frame(minHeight: 150)
                }
            }
        }
        .navigationTitle("Mock Server")
        .sheet(item: $selectedLog) { MockLogDetailView(entry: $0) }
        .sheet(isPresented: testBinding) { MockTestOutputView(text: store.testOutput ?? "") }
    }

    @ViewBuilder
    private func editor(_ store: MockEndpointStore) -> some View {
        @Bindable var store = store
        if let id = store.selectedEndpointID,
           let index = store.endpoints.firstIndex(where: { $0.id == id })
        {
            MockEndpointEditor(endpoint: $store.endpoints[index], store: store)
        } else {
            EmptyStateView(
                title: "No Endpoint Selected",
                systemImage: "point.topleft.down.to.point.bottomright.curvepath",
                message: "Select an endpoint, or add one to start mocking."
            )
        }
    }

    private var testBinding: Binding<Bool> {
        Binding(get: { store.testOutput != nil }, set: { if !$0 { store.testOutput = nil } })
    }
}

// MARK: - Server bar

private struct MockServerBar: View {
    @Bindable var store: MockEndpointStore
    @Binding var showProxy: Bool
    @Environment(\.toastCenter) private var toast

    var body: some View {
        HStack(spacing: Spacing.medium) {
            Circle().fill(statusColor).frame(width: 10, height: 10)
            Text(statusText).font(Typography.footnote).foregroundStyle(Palette.secondaryText)

            Divider().frame(height: 18)

            Text("Port").font(Typography.caption).foregroundStyle(Palette.secondaryText)
            TextField("8080", text: $store.port)
                .frame(width: 64).textFieldStyle(.roundedBorder).disabled(store.isRunning)

            Button {
                store.toggle()
            } label: {
                Label(store.isRunning ? "Stop" : "Start", systemImage: store.isRunning ? "stop.fill" : "play.fill")
            }
            .buttonStyle(.borderedProminent)
            .tint(store.isRunning ? Palette.danger : Palette.accent)

            if store.isRunning {
                urlChip(store.baseURL)
                if let lan = store.lanBaseURL { urlChip(lan) }
            }

            Spacer()

            Button("Proxy", systemImage: "arrow.triangle.branch") { showProxy.toggle() }
                .buttonStyle(.borderless)
                .popover(isPresented: $showProxy, arrowEdge: .bottom) { proxyPopover }

            Menu {
                Button("Import Config or OpenAPI…", systemImage: "square.and.arrow.down", action: store.importConfig)
                Button("Export Config…", systemImage: "square.and.arrow.up", action: store.exportConfig)
                Divider()
                Button("Responses Folder", systemImage: "folder", action: store.revealConfigFolder)
            } label: {
                Label("More", systemImage: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .padding(Spacing.medium)
    }

    private func urlChip(_ url: String) -> some View {
        HStack(spacing: Spacing.xxSmall) {
            Text(url).font(Typography.codeSmall)
            Button("Copy", systemImage: "doc.on.doc") {
                Clipboard.copy(url)
                toast.show("Copied URL")
            }
            .buttonStyle(.borderless).labelStyle(.iconOnly).controlSize(.small)
        }
        .padding(.horizontal, Spacing.small)
        .padding(.vertical, Spacing.xxSmall)
        .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
    }

    private var proxyPopover: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Text("Proxy Unmatched Requests").font(Typography.headline)
            Toggle("Enable proxying", isOn: $store.proxy.isEnabled)
            TextField("upstream host (e.g. api.example.com)", text: $store.proxy.upstreamBaseURL)
                .textFieldStyle(.roundedBorder)
                .disabled(!store.proxy.isEnabled)
            Toggle("Record responses as new endpoints", isOn: $store.proxy.recordResponses)
                .disabled(!store.proxy.isEnabled)
            Text("Requests that match no endpoint are forwarded to the upstream over HTTPS.")
                .font(Typography.footnote).foregroundStyle(Palette.secondaryText)
        }
        .padding(Spacing.large)
        .frame(width: 320)
    }

    private var statusColor: Color {
        switch store.status {
        case .stopped: Palette.neutral
        case .starting: Palette.warning
        case .running: Palette.success
        case .failed: Palette.danger
        }
    }

    private var statusText: String {
        switch store.status {
        case .stopped: "Stopped"
        case .starting: "Starting…"
        case let .running(port): "Running on :\(port)"
        case let .failed(reason): "Failed — \(reason)"
        }
    }
}

// MARK: - Endpoint list

private struct MockEndpointList: View {
    @Bindable var store: MockEndpointStore

    var body: some View {
        VStack(spacing: 0) {
            List(selection: $store.selectedEndpointID) {
                ForEach($store.endpoints) { $endpoint in
                    HStack(spacing: Spacing.small) {
                        Toggle("Enabled", isOn: $endpoint.isEnabled).labelsHidden().toggleStyle(.checkbox)
                        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                            Text(endpoint.path).font(Typography.code).lineLimit(1)
                            HStack(spacing: Spacing.xSmall) {
                                Text(endpoint.method.rawValue)
                                    .font(Typography.caption.weight(.semibold))
                                    .foregroundStyle(Palette.accent)
                                if endpoint.isDynamicPath {
                                    Image(systemName: "asterisk").font(.system(size: 8)).foregroundStyle(Palette.tertiaryText)
                                }
                                if endpoint.responses.count > 1 {
                                    Text("\(endpoint.responses.count)×").font(Typography.caption).foregroundStyle(Palette.tertiaryText)
                                }
                            }
                        }
                    }
                    .tag(endpoint.id)
                    .contextMenu {
                        Button("Duplicate", systemImage: "plus.square.on.square") { store.duplicateEndpoint(id: endpoint.id) }
                        Button("Delete", systemImage: "trash", role: .destructive) { store.removeEndpoint(id: endpoint.id) }
                    }
                }
            }
            Divider()
            HStack {
                Button("Add", systemImage: "plus", action: store.addEndpoint).buttonStyle(.borderless)
                Spacer()
                if let id = store.selectedEndpointID {
                    Button("Delete", systemImage: "minus", role: .destructive) { store.removeEndpoint(id: id) }
                        .buttonStyle(.borderless)
                }
            }
            .padding(Spacing.small)
        }
    }
}

// MARK: - Endpoint editor

private struct MockEndpointEditor: View {
    @Binding var endpoint: MockEndpoint
    let store: MockEndpointStore
    @State private var activeResponseID: UUID?
    @Environment(\.toastCenter) private var toast

    private var activeIndex: Int {
        endpoint.responses.firstIndex { $0.id == activeResponseID } ?? 0
    }

    var body: some View {
        Form {
            Section("Request") {
                TextField("Name", text: $endpoint.name)
                Picker("Method", selection: $endpoint.method) {
                    ForEach(HTTPMethod.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                TextField("Path", text: $endpoint.path).font(Typography.code)
                Text("Use :name for parameters (e.g. /users/:id) and * as a trailing wildcard.")
                    .font(Typography.footnote).foregroundStyle(Palette.secondaryText)
                TextField("Delay (ms)", value: $endpoint.delayMilliseconds, format: .number)
            }

            matchRules

            Section {
                if endpoint.responses.count > 1 {
                    Picker("Strategy", selection: $endpoint.strategy) {
                        ForEach(MockResponseStrategy.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Editing", selection: Binding(get: { activeResponseID ?? endpoint.responses.first?.id }, set: { activeResponseID = $0 })) {
                        ForEach(endpoint.responses) { Text($0.name).tag($0.id as UUID?) }
                    }
                }
                MockResponseEditor(
                    response: $endpoint.responses[activeIndex],
                    showWeight: endpoint.strategy == .weighted && endpoint.responses.count > 1,
                    store: store,
                    endpointID: endpoint.id
                )
                HStack {
                    Button("Add Response", systemImage: "plus") { store.addResponse(to: endpoint.id) }
                        .buttonStyle(.borderless)
                    if endpoint.responses.count > 1 {
                        Button("Remove Response", systemImage: "minus", role: .destructive) {
                            store.removeResponse(endpoint.responses[activeIndex].id, from: endpoint.id)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            } header: {
                Text("Responses")
            }

            Section("Actions") {
                Button("Copy as cURL", systemImage: "terminal") {
                    Clipboard.copy(store.curl(for: endpoint))
                    toast.show("Copied cURL")
                }
                Button("Test Endpoint", systemImage: "play.circle") {
                    let endpoint = endpoint
                    Task { await store.test(endpoint) }
                }
                .disabled(!store.isRunning || endpoint.isDynamicPath)
            }
        }
        .formStyle(.grouped)
    }

    private var matchRules: some View {
        Section {
            ForEach($endpoint.matchRules) { $rule in
                HStack(spacing: Spacing.small) {
                    Picker("", selection: $rule.target) {
                        ForEach(MockMatchTarget.allCases) { Text($0.title).tag($0) }
                    }.labelsHidden().fixedSize()
                    TextField("Key", text: $rule.key).textFieldStyle(.roundedBorder)
                    Picker("", selection: $rule.op) {
                        ForEach(MockMatchOperator.allCases) { Text($0.title).tag($0) }
                    }.labelsHidden().fixedSize()
                    if rule.op != .exists {
                        TextField("Value", text: $rule.value).textFieldStyle(.roundedBorder)
                    }
                    Button {
                        endpoint.matchRules.removeAll { $0.id == rule.id }
                    } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                }
            }
            Button("Add Match Rule", systemImage: "plus") {
                endpoint.matchRules.append(MockMatchRule())
            }
            .buttonStyle(.borderless)
        } header: {
            Text("Match Rules")
        } footer: {
            Text("All rules must pass for this endpoint to match, in addition to the method and path.")
                .font(Typography.footnote).foregroundStyle(Palette.secondaryText)
        }
    }
}

// MARK: - Response editor

private struct MockResponseEditor: View {
    @Binding var response: MockResponse
    let showWeight: Bool
    let store: MockEndpointStore
    let endpointID: UUID
    @Environment(\.toastCenter) private var toast

    var body: some View {
        TextField("Response Name", text: $response.name)
        TextField("Status Code", value: $response.statusCode, format: .number)
        TextField("Content-Type", text: $response.contentType)
        if showWeight {
            TextField("Weight", value: $response.weight, format: .number)
        }
        Picker("Body Source", selection: $response.source) {
            ForEach(MockResponseSource.allCases) { Text($0.title).tag($0) }
        }
        .pickerStyle(.segmented)

        if response.source == .inline {
            CodeEditor(text: $response.inlineBody, highlightsJSON: response.contentType.contains("json"))
                .frame(minHeight: 140)
                .overlay(RoundedRectangle(cornerRadius: Radius.small).strokeBorder(Palette.separator, lineWidth: 1))
            HStack {
                if response.contentType.contains("json") {
                    let valid = MockEndpointStore.isValidJSON(response.inlineBody)
                    Badge(valid ? "Valid JSON" : "Invalid JSON", systemImage: valid ? "checkmark" : "xmark",
                          tint: valid ? Palette.success : Palette.danger)
                }
                Spacer()
                Button("Format", systemImage: "wand.and.stars") { formatBody() }
                    .buttonStyle(.borderless)
                Button("Save to File…", systemImage: "square.and.arrow.down") {
                    store.saveBodyToFile(endpointID: endpointID, responseID: response.id)
                }
                .buttonStyle(.borderless)
            }
            Text("Supports {{uuid}}, {{timestamp}}, {{params.id}}, {{query.q}}, {{header.X}}.")
                .font(Typography.footnote).foregroundStyle(Palette.secondaryText)
        } else {
            LabeledContent("File") {
                Text(response.filePath.isEmpty ? "No file chosen" : (response.filePath as NSString).lastPathComponent)
                    .foregroundStyle(response.filePath.isEmpty ? Palette.tertiaryText : Palette.secondaryText)
                    .lineLimit(1).truncationMode(.middle)
            }
            HStack {
                Button("Choose File…", systemImage: "folder") { store.chooseFile(endpointID: endpointID, responseID: response.id) }
                if !response.filePath.isEmpty {
                    Button("Open", systemImage: "arrow.up.forward.app") { store.openFile(endpointID: endpointID, responseID: response.id) }
                }
            }
            Text("Read live on each request — edits to the file apply immediately.")
                .font(Typography.footnote).foregroundStyle(Palette.secondaryText)
        }

        DisclosureGroup("Headers") {
            ForEach($response.headers) { $header in
                HStack(spacing: Spacing.small) {
                    TextField("Key", text: $header.key).textFieldStyle(.roundedBorder)
                    TextField("Value", text: $header.value).textFieldStyle(.roundedBorder)
                    Button { response.headers.removeAll { $0.id == header.id } } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                }
            }
            Button("Add Header", systemImage: "plus") { response.headers.append(MockHeader()) }
                .buttonStyle(.borderless)
        }
    }

    private func formatBody() {
        if let pretty = JSONFormatter.prettyPrinted(response.inlineBody) {
            response.inlineBody = pretty
            toast.show("Formatted JSON")
        } else {
            toast.show("Invalid JSON", systemImage: "xmark.circle.fill", tint: .danger)
        }
    }
}

// MARK: - Request log

private struct MockRequestLogView: View {
    @Bindable var store: MockEndpointStore
    @Binding var selected: MockRequestLog?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                SectionHeader("Request Log")
                Spacer()
                if !store.requestLog.isEmpty {
                    Button("Clear", action: store.clearLog).buttonStyle(.borderless)
                }
            }
            .padding(Spacing.small)
            Divider()
            if store.requestLog.isEmpty {
                Text("Requests appear here when the server is hit.")
                    .font(Typography.footnote).foregroundStyle(Palette.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(store.requestLog) { entry in
                    Button { selected = entry } label: { row(entry) }.buttonStyle(.plain)
                }
            }
        }
    }

    private func row(_ entry: MockRequestLog) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: icon(entry.outcome)).foregroundStyle(tint(entry.outcome))
            Text(entry.method).font(Typography.codeSmall.weight(.semibold)).frame(width: 56, alignment: .leading)
            Text(entry.path).font(Typography.codeSmall).lineLimit(1)
            Spacer()
            Text("\(entry.statusCode)").font(Typography.codeSmall).foregroundStyle(Palette.secondaryText)
            Text(entry.date, format: .dateTime.hour().minute().second())
                .font(Typography.caption).foregroundStyle(Palette.tertiaryText)
        }
        .contentShape(Rectangle())
    }

    private func icon(_ outcome: MockRequestOutcome) -> String {
        switch outcome {
        case .matched: "checkmark.circle.fill"
        case .proxied: "arrow.triangle.branch"
        case .unmatched: "questionmark.circle"
        }
    }

    private func tint(_ outcome: MockRequestOutcome) -> Color {
        switch outcome {
        case .matched: Palette.success
        case .proxied: Palette.info
        case .unmatched: Palette.warning
        }
    }
}

// MARK: - Detail sheets

private struct MockLogDetailView: View {
    let entry: MockRequestLog
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("\(entry.method) \(entry.path)").font(Typography.headline)
                Spacer()
                Text("\(entry.statusCode)").font(Typography.headline).foregroundStyle(Palette.secondaryText)
            }
            .padding(Spacing.large)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.large) {
                    if !entry.query.isEmpty { section("Query", entry.query) }
                    if !entry.requestHeaders.isEmpty {
                        section("Request Headers", entry.requestHeaders.sorted { $0.key < $1.key }
                            .map { "\($0.key): \($0.value)" }.joined(separator: "\n"))
                    }
                    if !entry.requestBody.isEmpty { section("Request Body", entry.requestBody) }
                    section("Response Body", entry.responseBody.isEmpty ? "(empty)" : entry.responseBody)
                }
                .padding(Spacing.large)
            }
            Divider()
            HStack { Spacer(); Button("Done") { dismiss() }.keyboardShortcut(.defaultAction) }.padding(Spacing.medium)
        }
        .frame(width: 560, height: 520)
    }

    private func section(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            SectionHeader(title)
            Text(body).font(Typography.codeSmall).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct MockTestOutputView: View {
    let text: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack { Text("Test Result").font(Typography.headline); Spacer() }.padding(Spacing.large)
            Divider()
            ScrollView {
                Text(text).font(Typography.code).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(Spacing.large)
            }
            Divider()
            HStack { Spacer(); Button("Done") { dismiss() }.keyboardShortcut(.defaultAction) }.padding(Spacing.medium)
        }
        .frame(width: 520, height: 420)
    }
}
