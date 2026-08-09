import SwiftData
import SwiftUI

/// The Appearance settings pane: light/dark preference, accent color, and
/// surface styling.
struct AppearanceSettingsView: View {
    @Bindable var store: SettingsStore

    var body: some View {
        SettingsPaneScaffold(
            title: "Appearance",
            subtitle: "Control how DevKit looks across the app."
        ) {
            Section("Theme") {
                Picker("Appearance", selection: appearanceBinding) {
                    ForEach(AppearancePreference.allCases) { preference in
                        Label(preference.title, systemImage: preference.systemImage)
                            .tag(preference)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Section("Accent Color") {
                accentGrid
            }

            Section {
                Toggle("Use Liquid Glass surfaces", isOn: liquidGlassBinding)
            } header: {
                Text("Surfaces")
            } footer: {
                Text("Renders translucent Liquid Glass materials where macOS supports them. Turn off for a flat, fully opaque appearance.")
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }

    private var accentGrid: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 40), spacing: Spacing.medium)],
            spacing: Spacing.medium
        ) {
            ForEach(AppearanceSettings.accentSwatches, id: \.self) { hex in
                swatch(hex)
            }
        }
        .padding(.vertical, Spacing.xSmall)
    }

    private func swatch(_ hex: String) -> some View {
        let isSelected = store.settings.appearance.accentColorHex.caseInsensitiveCompare(hex) == .orderedSame
        return Button {
            store.setAccentColor(hex: hex)
        } label: {
            Circle()
                .fill(Color(hex: hex))
                .frame(width: 28, height: 28)
                .overlay(
                    Circle()
                        .strokeBorder(Palette.primaryText.opacity(isSelected ? 0.9 : 0), lineWidth: 2)
                        .padding(-3)
                )
                .overlay {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
        }
        .buttonStyle(.plain)
        .help(hex.uppercased())
        .accessibilityLabel("Accent color \(hex)")
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
    }

    private var appearanceBinding: Binding<AppearancePreference> {
        Binding(
            get: { store.settings.appearance.preference },
            set: { store.setAppearancePreference($0) }
        )
    }

    private var liquidGlassBinding: Binding<Bool> {
        Binding(
            get: { store.settings.appearance.prefersLiquidGlass },
            set: { store.setLiquidGlassEnabled($0) }
        )
    }
}

#Preview {
    let store = SettingsStore(
        repository: InMemorySettingsRepository(),
        secureStore: InMemorySecureStore()
    )
    AppearanceSettingsView(store: store)
        .frame(width: 680, height: 560)
}
