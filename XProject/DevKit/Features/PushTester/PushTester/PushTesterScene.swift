import SwiftUI

/// The Push Notification tester: compose a payload and deliver it to a booted
/// simulator or a physical device via APNs.
public struct PushTesterScene: View {
    @State private var store = PushTesterStore()

    public init() {}

    public var body: some View {
        @Bindable var store = store

        VStack(spacing: 0) {
            header(store)
            Divider()
            HSplitView {
                ScrollView {
                    Form {
                        targetSection(store)
                        payloadSection(store)
                    }
                    .formStyle(.grouped)
                }
                .frame(minWidth: 380)

                rightPane(store)
                    .frame(minWidth: 320)
            }
        }
        .navigationTitle("Push Notifications")
        .task { await store.loadSimulators() }
    }

    // MARK: Header

    private func header(_ store: PushTesterStore) -> some View {
        @Bindable var store = store
        return HStack(spacing: Spacing.medium) {
            Picker("Target", selection: $store.mode) {
                ForEach(PushMode.allCases) { Label($0.title, systemImage: $0.systemImage).tag($0) }
            }
            .pickerStyle(.segmented)
            .fixedSize()

            Spacer()

            Button {
                Task { await store.send() }
            } label: {
                if store.result.isLoading {
                    ProgressView().controlSize(.small)
                } else {
                    Label("Send", systemImage: "paperplane.fill")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!store.canSend)
        }
        .padding(Spacing.medium)
    }

    // MARK: Target configuration

    @ViewBuilder
    private func targetSection(_ store: PushTesterStore) -> some View {
        @Bindable var store = store
        switch store.mode {
        case .simulator:
            Section("Simulator") {
                HStack {
                    Picker("Device", selection: $store.selectedDeviceUDID) {
                        Text("None").tag(String?.none)
                        ForEach(store.bootedDevices) { device in
                            Text(device.name).tag(String?.some(device.udid))
                        }
                    }
                    Button("Refresh", systemImage: "arrow.clockwise") {
                        Task { await store.loadSimulators() }
                    }
                    .labelStyle(.iconOnly)
                }
                if store.bootedDevices.isEmpty {
                    Text("No booted simulators. Boot one from the Xcode tools first.")
                        .font(Typography.footnote)
                        .foregroundStyle(Palette.secondaryText)
                }
                TextField("App Bundle ID", text: $store.simulatorBundleID)
                    .textFieldStyle(.roundedBorder)
            }
        case .device:
            Section {
                HStack {
                    Button("Load .p8 Key…", systemImage: "key", action: store.loadKeyFile)
                    if store.deviceConfig.hasKey {
                        Badge("Key loaded", systemImage: "checkmark.circle", tint: Palette.success)
                    }
                }
                TextField("Key ID", text: $store.deviceConfig.keyID)
                TextField("Team ID", text: $store.deviceConfig.teamID)
                TextField("App Bundle ID (apns-topic)", text: $store.deviceConfig.bundleID)
                TextField("Device Token", text: $store.deviceConfig.deviceToken)
                    .font(Typography.codeSmall)
                Picker("Environment", selection: $store.deviceConfig.environment) {
                    ForEach(APNsEnvironment.allCases) { Text($0.title).tag($0) }
                }
            } header: {
                Text("APNs Credentials")
            } footer: {
                Text("The .p8 key is stored in your Keychain, never in plain text. Use the Sandbox environment for development builds.")
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    // MARK: Payload

    private func payloadSection(_ store: PushTesterStore) -> some View {
        @Bindable var store = store
        return Group {
            Section("Alert") {
                TextField("Title", text: $store.payload.title)
                TextField("Subtitle", text: $store.payload.subtitle)
                TextField("Body", text: $store.payload.body, axis: .vertical)
                    .lineLimit(2 ... 4)
            }

            Section("Options") {
                TextField("Badge", text: $store.payload.badge)
                TextField("Sound", text: $store.payload.sound)
                TextField("Category", text: $store.payload.category)
                TextField("Thread ID", text: $store.payload.threadID)
                Picker("Interruption Level", selection: $store.payload.interruptionLevel) {
                    Text("Default").tag(InterruptionLevel?.none)
                    ForEach(InterruptionLevel.allCases) { Text($0.title).tag(InterruptionLevel?.some($0)) }
                }
            }

            Section {
                Toggle("Mutable Content (rich)", isOn: $store.payload.mutableContent)
                TextField("Attachment URL", text: $store.payload.attachmentURL)
                    .font(Typography.codeSmall)
                Toggle("Silent (content-available)", isOn: $store.payload.contentAvailable)
            } header: {
                Text("Rich & Background")
            } footer: {
                Text("Rich media requires the app to include a Notification Service Extension that downloads the attachment URL. Mutable content lets it modify the notification before display.")
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }

            Section("Custom JSON") {
                TextEditor(text: $store.payload.customJSON)
                    .font(Typography.code)
                    .frame(minHeight: 80)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.small)
                            .strokeBorder(Palette.separator, lineWidth: 1)
                    )
            }
        }
    }

    // MARK: Right pane

    private func rightPane(_ store: PushTesterStore) -> some View {
        VStack(spacing: 0) {
            HStack {
                SectionHeader("Payload Preview")
                Spacer()
                Button("Copy", systemImage: "doc.on.doc") { Clipboard.copy(store.payloadPreview) }
                    .buttonStyle(.borderless)
            }
            .padding(Spacing.medium)
            Divider()
            ScrollView {
                Text(store.payloadPreview)
                    .font(Typography.code)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.medium)
            }
            Divider()
            resultView(store.result)
                .frame(height: 120)
        }
    }

    @ViewBuilder
    private func resultView(_ state: Loadable<PushResult>) -> some View {
        switch state {
        case .idle:
            centeredHint("Compose a payload and press Send.", systemImage: "paperplane")
        case .loading:
            ProgressView("Sending…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error):
            resultBanner(success: false, title: "Failed", detail: error.message, code: nil, apnsID: nil)
        case let .loaded(result):
            resultBanner(
                success: result.isSuccess,
                title: result.isSuccess ? "Sent" : "Rejected",
                detail: result.message,
                code: result.statusCode,
                apnsID: result.apnsID
            )
        }
    }

    private func resultBanner(success: Bool, title: String, detail: String, code: Int?, apnsID: String?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack(spacing: Spacing.small) {
                Image(systemName: success ? "checkmark.circle.fill" : "xmark.octagon.fill")
                    .foregroundStyle(success ? Palette.success : Palette.danger)
                Text(title).font(Typography.headline)
                if let code { Badge("HTTP \(code)", tint: success ? Palette.success : Palette.warning) }
            }
            Text(detail).font(Typography.footnote).foregroundStyle(Palette.secondaryText)
            if let apnsID { Text("apns-id: \(apnsID)").font(Typography.codeSmall).foregroundStyle(Palette.tertiaryText) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(Spacing.medium)
    }

    private func centeredHint(_ text: String, systemImage: String) -> some View {
        VStack(spacing: Spacing.small) {
            Image(systemName: systemImage).font(.title2).foregroundStyle(Palette.tertiaryText)
            Text(text).font(Typography.footnote).foregroundStyle(Palette.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
