import SwiftUI

/// The request editor: method, URL, send, and tabbed configuration for query
/// params, headers, body, and environment variables.
struct APIRequestEditorView: View {
    @Bindable var store: APIClientStore
    @State private var tab: RequestTab = .params

    private enum RequestTab: String, CaseIterable, Identifiable {
        case params = "Params"
        case headers = "Headers"
        case body = "Body"
        case variables = "Variables"
        var id: String { rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            requestBar
            Divider()
            Picker("Section", selection: $tab) {
                ForEach(RequestTab.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(Spacing.small)
            Divider()
            ScrollView { content }
        }
    }

    private var requestBar: some View {
        HStack(spacing: Spacing.small) {
            Picker("Method", selection: $store.method) {
                ForEach(HTTPMethod.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .labelsHidden()
            .fixedSize()

            TextField("https://api.example.com/endpoint", text: $store.urlText)
                .textFieldStyle(.roundedBorder)
                .font(Typography.code)
                .onSubmit { Task { await store.send() } }

            Button {
                Task { await store.send() }
            } label: {
                if store.response.isLoading {
                    ProgressView().controlSize(.small)
                } else {
                    Text("Send")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!store.canSend)
        }
        .padding(Spacing.medium)
    }

    @ViewBuilder
    private var content: some View {
        switch tab {
        case .params:
            KeyValueEditor(items: $store.queryParams, onAdd: store.addQueryParam, onRemove: store.removeQueryParam)
        case .headers:
            KeyValueEditor(items: $store.headers, onAdd: store.addHeader, onRemove: store.removeHeader)
        case .body:
            bodyEditor
        case .variables:
            variablesEditor
        }
    }

    private var bodyEditor: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Picker("Body", selection: $store.bodyKind) {
                ForEach(HTTPBodyKind.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .fixedSize()

            if store.bodyKind == .none {
                Text("This request has no body.")
                    .foregroundStyle(Palette.secondaryText)
            } else {
                CodeEditor(text: $store.bodyText, highlightsJSON: store.bodyKind == .json)
                    .frame(minHeight: 160)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.small)
                            .strokeBorder(Palette.separator, lineWidth: 1)
                    )
                if store.bodyKind == .json {
                    Button("Format JSON", systemImage: "wand.and.stars") {
                        if let pretty = JSONFormatter.prettyPrinted(store.bodyText) { store.bodyText = pretty }
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
        .padding(Spacing.large)
    }

    private var variablesEditor: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text("Reference these anywhere with {{name}}.")
                .font(Typography.footnote)
                .foregroundStyle(Palette.secondaryText)
            ForEach($store.variables) { $variable in
                HStack(spacing: Spacing.small) {
                    TextField("Name", text: $variable.key)
                        .textFieldStyle(.roundedBorder)
                    TextField("Value", text: $variable.value)
                        .textFieldStyle(.roundedBorder)
                    Button { store.removeVariable(variable) } label: {
                        Image(systemName: "minus.circle")
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(Palette.secondaryText)
                }
            }
            Button("Add Variable", systemImage: "plus", action: store.addVariable)
                .buttonStyle(.borderless)
        }
        .padding(Spacing.large)
    }
}
