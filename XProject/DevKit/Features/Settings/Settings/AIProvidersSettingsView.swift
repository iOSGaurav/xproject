import SwiftData
import SwiftUI

/// The AI Providers pane: manage provider connections and their credentials.
///
/// API keys are never shown in the list and never stored in the settings record;
/// they are read from and written to the secure store only within the editor.
struct AIProvidersSettingsView: View {
    @Bindable var store: SettingsStore
    @State private var editingProvider: AIProviderConfiguration?

    var body: some View {
        SettingsPaneScaffold(
            title: "AI Providers",
            subtitle: "Connect the AI services DevKit uses for chat, reviews, and generation."
        ) {
            Section {
                if store.settings.ai.providers.isEmpty {
                    Text("No providers configured. Add one to enable AI features.")
                        .foregroundStyle(Palette.secondaryText)
                } else {
                    ForEach(store.settings.ai.providers) { provider in
                        row(for: provider)
                    }
                }
            } header: {
                HStack {
                    Text("Providers")
                    Spacer()
                    addMenu
                }
            }
        }
        .sheet(item: $editingProvider) { provider in
            AIProviderEditorView(store: store, provider: provider)
        }
    }

    private var addMenu: some View {
        Menu {
            ForEach(AIProviderKind.allCases) { kind in
                Button {
                    let created = store.addProvider(kind: kind)
                    editingProvider = created
                } label: {
                    Label(kind.title, systemImage: kind.systemImage)
                }
            }
        } label: {
            Label("Add Provider", systemImage: "plus")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    private func row(for provider: AIProviderConfiguration) -> some View {
        let isDefault = store.settings.ai.defaultProviderID == provider.id
        return Button {
            editingProvider = provider
        } label: {
            HStack(spacing: Spacing.medium) {
                Image(systemName: provider.kind.systemImage)
                    .frame(width: 22)
                    .foregroundStyle(Palette.accent)

                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    HStack(spacing: Spacing.small) {
                        Text(provider.displayName)
                            .foregroundStyle(Palette.primaryText)
                        if isDefault {
                            Badge("Default", systemImage: "star.fill", tint: Palette.accent)
                        }
                    }
                    Text(provider.model)
                        .font(Typography.footnote)
                        .foregroundStyle(Palette.secondaryText)
                }

                Spacer()

                statusBadge(for: provider)

                Toggle("Enabled", isOn: enabledBinding(for: provider))
                    .labelsHidden()
                    .toggleStyle(.switch)

                Image(systemName: "chevron.right")
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.tertiaryText)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, Spacing.xxSmall)
    }

    @ViewBuilder
    private func statusBadge(for provider: AIProviderConfiguration) -> some View {
        if !provider.kind.requiresAPIKey {
            Badge("Local", systemImage: "desktopcomputer", tint: Palette.info)
        } else if provider.hasAPIKey {
            Badge("Key set", systemImage: "key.fill", tint: Palette.success)
        } else {
            Badge("No key", systemImage: "key", tint: Palette.warning)
        }
    }

    private func enabledBinding(for provider: AIProviderConfiguration) -> Binding<Bool> {
        Binding(
            get: { provider.isEnabled },
            set: { newValue in
                var updated = provider
                updated.isEnabled = newValue
                store.updateProvider(updated)
            }
        )
    }
}

/// A modal editor for a single AI provider, including its secure API key.
private struct AIProviderEditorView: View {
    let store: SettingsStore
    let provider: AIProviderConfiguration

    @Environment(\.dismiss) private var dismiss

    @State private var draft: AIProviderConfiguration
    @State private var apiKey = ""
    @State private var originalKey = ""
    @State private var isLoadingKey = true

    init(store: SettingsStore, provider: AIProviderConfiguration) {
        self.store = store
        self.provider = provider
        _draft = State(initialValue: provider)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            Form {
                Section("Connection") {
                    TextField("Display Name", text: $draft.displayName)
                    TextField("Base URL", text: $draft.baseURLString)
                        .textContentType(.URL)
                    TextField("Model", text: $draft.model)
                }

                if draft.kind.requiresAPIKey {
                    Section {
                        SecureField("API Key", text: $apiKey)
                            .disabled(isLoadingKey)
                        if !originalKey.isEmpty {
                            Button("Remove Stored Key", role: .destructive) {
                                apiKey = ""
                            }
                        }
                    } header: {
                        Text("Credentials")
                    } footer: {
                        Text("Stored securely in the macOS Keychain — never written to the settings database or logs.")
                            .font(Typography.footnote)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }

                Section {
                    Toggle("Set as Default Provider", isOn: defaultBinding)
                    Button("Remove Provider", role: .destructive, action: remove)
                }
            }
            .formStyle(.grouped)

            footer
        }
        .frame(width: 460, height: 460)
        .task { await loadKey() }
    }

    private var header: some View {
        HStack(spacing: Spacing.medium) {
            Image(systemName: draft.kind.systemImage)
                .font(.title)
                .foregroundStyle(Palette.accent)
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(draft.kind.title).font(Typography.headline)
                Text("Provider configuration").font(Typography.footnote).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(Spacing.large)
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("Save", action: save)
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
        }
        .padding(Spacing.large)
    }

    private var defaultBinding: Binding<Bool> {
        Binding(
            get: { store.settings.ai.defaultProviderID == draft.id },
            set: { isDefault in if isDefault { store.setDefaultProvider(id: draft.id) } }
        )
    }

    private func loadKey() async {
        let stored = await store.apiKey(for: provider.id) ?? ""
        apiKey = stored
        originalKey = stored
        isLoadingKey = false
    }

    private func save() {
        store.updateProvider(draft)
        if apiKey != originalKey {
            let keyToStore = apiKey
            let id = draft.id
            Task { await store.setAPIKey(keyToStore, for: id) }
        }
        dismiss()
    }

    private func remove() {
        let id = draft.id
        Task { await store.removeProvider(id: id) }
        dismiss()
    }
}

#Preview {
    let sample = AppSettings(
        ai: AISettings(providers: [
            AIProviderConfiguration(kind: .anthropic, hasAPIKey: true),
            AIProviderConfiguration(kind: .ollama),
        ])
    )
    let store = SettingsStore(
        repository: InMemorySettingsRepository(),
        secureStore: InMemorySecureStore(),
        initial: sample
    )
    AIProvidersSettingsView(store: store)
        .frame(width: 700, height: 560)
}
