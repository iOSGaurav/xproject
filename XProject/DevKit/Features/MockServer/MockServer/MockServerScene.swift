import SwiftUI

/// The Mock Server feature: define endpoints, back them with inline or file JSON,
/// run a local HTTP server, and watch incoming requests.
public struct MockServerScene: View {
    @State private var store = MockEndpointStore()

    public init() {}

    public var body: some View {
        @Bindable var store = store

        VStack(spacing: 0) {
            serverBar(store)
            Divider()
            HSplitView {
                endpointList(store)
                    .frame(minWidth: 220, maxWidth: 320)
                VSplitView {
                    editor(store)
                        .frame(minHeight: 280)
                    requestLog(store)
                        .frame(minHeight: 140)
                }
            }
        }
        .navigationTitle("Mock Server")
    }

    // MARK: Server bar

    private func serverBar(_ store: MockEndpointStore) -> some View {
        @Bindable var store = store
        return HStack(spacing: Spacing.medium) {
            Circle()
                .fill(statusColor(store.status))
                .frame(width: 10, height: 10)
            Text(statusText(store.status))
                .font(Typography.footnote)
                .foregroundStyle(Palette.secondaryText)

            Divider().frame(height: 18)

            Text("Port")
                .font(Typography.caption)
                .foregroundStyle(Palette.secondaryText)
            TextField("8080", text: $store.port)
                .frame(width: 70)
                .textFieldStyle(.roundedBorder)
                .disabled(store.isRunning)

            Button {
                store.toggle()
            } label: {
                Label(store.isRunning ? "Stop" : "Start", systemImage: store.isRunning ? "stop.fill" : "play.fill")
            }
            .buttonStyle(.borderedProminent)
            .tint(store.isRunning ? Palette.danger : Palette.accent)

            if store.isRunning {
                HStack(spacing: Spacing.xSmall) {
                    Text(store.baseURL).font(Typography.code)
                    Button("Copy", systemImage: "doc.on.doc") { Clipboard.copy(store.baseURL) }
                        .buttonStyle(.borderless)
                        .labelStyle(.iconOnly)
                }
            }

            Spacer()

            Button("Responses Folder", systemImage: "folder", action: store.revealConfigFolder)
                .buttonStyle(.borderless)
        }
        .padding(Spacing.medium)
    }

    // MARK: Endpoint list

    private func endpointList(_ store: MockEndpointStore) -> some View {
        @Bindable var store = store
        return VStack(spacing: 0) {
            List(selection: $store.selectedEndpointID) {
                ForEach($store.endpoints) { $endpoint in
                    HStack(spacing: Spacing.small) {
                        Toggle("Enabled", isOn: $endpoint.isEnabled).labelsHidden().toggleStyle(.checkbox)
                        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                            Text(endpoint.path).font(Typography.code).lineLimit(1)
                            Text(endpoint.method.rawValue)
                                .font(Typography.caption.weight(.semibold))
                                .foregroundStyle(Palette.accent)
                        }
                    }
                    .tag(endpoint.id)
                    .contextMenu {
                        Button("Delete", role: .destructive) { store.removeEndpoint(id: endpoint.id) }
                    }
                }
            }
            Divider()
            HStack {
                Button("Add", systemImage: "plus", action: store.addEndpoint)
                    .buttonStyle(.borderless)
                Spacer()
                if let id = store.selectedEndpointID {
                    Button("Remove", systemImage: "minus", role: .destructive) { store.removeEndpoint(id: id) }
                        .buttonStyle(.borderless)
                }
            }
            .padding(Spacing.small)
        }
    }

    // MARK: Editor

    @ViewBuilder
    private func editor(_ store: MockEndpointStore) -> some View {
        @Bindable var store = store
        if let id = store.selectedEndpointID,
           let index = store.endpoints.firstIndex(where: { $0.id == id })
        {
            MockEndpointEditor(endpoint: $store.endpoints[index], store: store, endpointID: id)
        } else {
            EmptyStateView(
                title: "No Endpoint Selected",
                systemImage: "point.topleft.down.to.point.bottomright.curvepath",
                message: "Select an endpoint, or add one to start mocking."
            )
        }
    }

    // MARK: Request log

    private func requestLog(_ store: MockEndpointStore) -> some View {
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
                centeredHint("Requests will appear here when the server is hit.")
            } else {
                List(store.requestLog) { entry in
                    HStack(spacing: Spacing.small) {
                        Image(systemName: entry.matched ? "checkmark.circle.fill" : "questionmark.circle")
                            .foregroundStyle(entry.matched ? Palette.success : Palette.warning)
                        Text(entry.method).font(Typography.codeSmall.weight(.semibold)).frame(width: 56, alignment: .leading)
                        Text(entry.path).font(Typography.codeSmall).lineLimit(1)
                        Spacer()
                        Text("\(entry.statusCode)").font(Typography.codeSmall).foregroundStyle(Palette.secondaryText)
                        Text(entry.date, format: .dateTime.hour().minute().second())
                            .font(Typography.caption)
                            .foregroundStyle(Palette.tertiaryText)
                    }
                }
            }
        }
    }

    // MARK: Helpers

    private func centeredHint(_ text: String) -> some View {
        Text(text)
            .font(Typography.footnote)
            .foregroundStyle(Palette.secondaryText)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func statusColor(_ status: MockServerStatus) -> Color {
        switch status {
        case .stopped: Palette.neutral
        case .starting: Palette.warning
        case .running: Palette.success
        case .failed: Palette.danger
        }
    }

    private func statusText(_ status: MockServerStatus) -> String {
        switch status {
        case .stopped: "Stopped"
        case .starting: "Starting…"
        case let .running(port): "Running on :\(port)"
        case let .failed(reason): "Failed — \(reason)"
        }
    }
}

/// The editor for a single mock endpoint.
private struct MockEndpointEditor: View {
    @Binding var endpoint: MockEndpoint
    let store: MockEndpointStore
    let endpointID: UUID

    var body: some View {
        Form {
            Section("Request") {
                TextField("Name", text: $endpoint.name)
                Picker("Method", selection: $endpoint.method) {
                    ForEach(HTTPMethod.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                TextField("Path", text: $endpoint.path)
                    .font(Typography.code)
            }

            Section("Response") {
                TextField("Status Code", value: $endpoint.statusCode, format: .number)
                TextField("Content-Type", text: $endpoint.contentType)
                TextField("Delay (ms)", value: $endpoint.delayMilliseconds, format: .number)
                Picker("Body Source", selection: $endpoint.source) {
                    ForEach(MockResponseSource.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            }

            if endpoint.source == .inline {
                Section {
                    TextEditor(text: $endpoint.inlineBody)
                        .font(Typography.code)
                        .frame(minHeight: 140)
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.small)
                                .strokeBorder(Palette.separator, lineWidth: 1)
                        )
                    Button("Save to File…", systemImage: "square.and.arrow.down") {
                        store.saveBodyToFile(for: endpointID)
                    }
                } header: {
                    Text("Inline Body")
                }
            } else {
                Section("JSON File") {
                    LabeledContent("File") {
                        Text(endpoint.filePath.isEmpty ? "No file chosen" : (endpoint.filePath as NSString).lastPathComponent)
                            .foregroundStyle(endpoint.filePath.isEmpty ? Palette.tertiaryText : Palette.secondaryText)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    HStack {
                        Button("Choose File…", systemImage: "folder") { store.chooseFile(for: endpointID) }
                        if !endpoint.filePath.isEmpty {
                            Button("Open", systemImage: "arrow.up.forward.app") { store.openFile(for: endpointID) }
                        }
                    }
                    Text("The file is read live on each request, so edits to it apply immediately.")
                        .font(Typography.footnote)
                        .foregroundStyle(Palette.secondaryText)
                }
            }

            Section("Headers") {
                ForEach($endpoint.headers) { $header in
                    HStack(spacing: Spacing.small) {
                        TextField("Key", text: $header.key).textFieldStyle(.roundedBorder)
                        TextField("Value", text: $header.value).textFieldStyle(.roundedBorder)
                        Button {
                            endpoint.headers.removeAll { $0.id == header.id }
                        } label: {
                            Image(systemName: "minus.circle")
                        }
                        .buttonStyle(.borderless)
                    }
                }
                Button("Add Header", systemImage: "plus") {
                    endpoint.headers.append(MockHeader())
                }
                .buttonStyle(.borderless)
            }
        }
        .formStyle(.grouped)
    }
}
