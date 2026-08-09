import SwiftData
import SwiftUI

/// The Keyboard Shortcuts pane: lists rebindable commands grouped by category,
/// showing each command's effective shortcut with controls to rebind or reset.
struct ShortcutsSettingsView: View {
    @Bindable var store: SettingsStore

    var body: some View {
        SettingsPaneScaffold(
            title: "Keyboard Shortcuts",
            subtitle: "Rebind commands to the keys that suit you. Click a shortcut to record a new one."
        ) {
            ForEach(ShortcutCommand.Category.allCases) { category in
                Section(category.title) {
                    ForEach(ShortcutCatalog.commands(in: category)) { command in
                        row(for: command)
                    }
                }
            }
        }
    }

    private func row(for command: ShortcutCommand) -> some View {
        let current = store.shortcut(for: command)
        let overridden = store.isOverridden(command)

        return HStack(spacing: Spacing.medium) {
            Image(systemName: command.systemImage)
                .frame(width: 22)
                .foregroundStyle(Palette.secondaryText)

            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(command.title)
                Text(command.subtitle)
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }

            Spacer()

            if overridden {
                Button {
                    store.resetShortcut(commandID: command.id)
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .buttonStyle(.borderless)
                .help("Reset to default (\(command.defaultShortcut.displayString))")
            }

            ShortcutRecorderField(shortcut: current) { captured in
                store.setShortcut(captured)
            }
            .frame(width: 110, height: 24)
            .fixedSize()
        }
        .padding(.vertical, Spacing.xxSmall)
    }
}

#Preview {
    let store = SettingsStore(
        repository: InMemorySettingsRepository(),
        secureStore: InMemorySecureStore()
    )
    ShortcutsSettingsView(store: store)
        .frame(width: 700, height: 620)
}
