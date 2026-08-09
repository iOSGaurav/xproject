import SwiftUI

/// The Plugins pane: enable or disable installed plugins and manage the
/// capabilities each one is granted.
struct PluginsSettingsView: View {
    @Bindable var model: PluginsSettingsModel

    var body: some View {
        SettingsPaneScaffold(
            title: "Plugins",
            subtitle: "Manage installed plugins and the permissions they hold."
        ) {
            switch model.plugins {
            case .idle, .loading:
                Section {
                    HStack(spacing: Spacing.small) {
                        ProgressView().controlSize(.small)
                        Text("Loading plugins…").foregroundStyle(Palette.secondaryText)
                    }
                }
            case let .failed(error):
                Section {
                    Label(error.message, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(Palette.danger)
                }
            case let .loaded(plugins):
                if plugins.isEmpty {
                    Section {
                        Text("No plugins installed. Drop a plugin bundle into the DevKit plugins folder to add one.")
                            .foregroundStyle(Palette.secondaryText)
                    }
                } else {
                    ForEach(plugins) { plugin in
                        pluginSection(plugin)
                    }
                }
            }
        }
        .task { await model.load() }
    }

    private func pluginSection(_ plugin: InstalledPlugin) -> some View {
        Section {
            Text(plugin.manifest.summary)
                .font(Typography.footnote)
                .foregroundStyle(Palette.secondaryText)

            LabeledContent("Author", value: plugin.manifest.author)
            LabeledContent("Version", value: plugin.manifest.version.description)

            Toggle("Enabled", isOn: enabledBinding(for: plugin))

            if let reason = plugin.failureReason, plugin.state == .failed {
                Label(reason, systemImage: "exclamationmark.octagon")
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.danger)
            }

            if !plugin.manifest.permissions.isEmpty {
                DisclosureGroup("Permissions") {
                    ForEach(plugin.manifest.permissions, id: \.capability) { permission in
                        capabilityRow(permission, for: plugin)
                    }
                }
            }
        } header: {
            HStack(spacing: Spacing.small) {
                Image(systemName: plugin.manifest.iconSystemImage)
                Text(plugin.manifest.name)
                Spacer()
                stateBadge(plugin.state)
            }
        }
    }

    private func capabilityRow(
        _ permission: PluginManifest.PermissionRequest,
        for plugin: InstalledPlugin
    ) -> some View {
        Toggle(isOn: capabilityBinding(permission.capability, for: plugin)) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                HStack(spacing: Spacing.small) {
                    Text(permission.capability.displayName)
                    riskBadge(permission.capability.risk)
                }
                Text(permission.reason)
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    private func stateBadge(_ state: PluginState) -> some View {
        let tint: Color = switch state {
        case .active: Palette.success
        case .failed: Palette.danger
        case .inactive: Palette.neutral
        case .installed, .resolved: Palette.info
        }
        return Badge(state.rawValue.capitalized, tint: tint)
    }

    private func riskBadge(_ risk: PluginCapability.Risk) -> some View {
        let (label, tint): (String, Color) = switch risk {
        case .high: ("High", Palette.danger)
        case .medium: ("Medium", Palette.warning)
        case .low: ("Low", Palette.neutral)
        }
        return Badge(label, tint: tint)
    }

    private func enabledBinding(for plugin: InstalledPlugin) -> Binding<Bool> {
        Binding(
            get: { model.isEnabled(plugin) },
            set: { enabled in Task { await model.setEnabled(enabled, for: plugin.id) } }
        )
    }

    private func capabilityBinding(
        _ capability: PluginCapability,
        for plugin: InstalledPlugin
    ) -> Binding<Bool> {
        Binding(
            get: { plugin.grantedCapabilities.contains(capability) },
            set: { granted in Task { await model.setCapability(capability, granted: granted, for: plugin) } }
        )
    }
}
