import SwiftUI

/// A top-level pane of the Settings feature, selected from the settings sidebar.
enum SettingsPane: String, CaseIterable, Identifiable {
    case appearance
    case shortcuts
    case aiProviders
    case plugins
    case updates
    case developer

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appearance: "Appearance"
        case .shortcuts: "Keyboard Shortcuts"
        case .aiProviders: "AI Providers"
        case .plugins: "Plugins"
        case .updates: "Updates"
        case .developer: "Developer"
        }
    }

    var systemImage: String {
        switch self {
        case .appearance: "paintpalette"
        case .shortcuts: "keyboard"
        case .aiProviders: "brain"
        case .plugins: "puzzlepiece.extension"
        case .updates: "arrow.triangle.2.circlepath"
        case .developer: "hammer"
        }
    }
}

/// A consistent scaffold for every settings pane: a titled header above a
/// grouped form, so all panes share one layout rhythm.
struct SettingsPaneScaffold<Content: View>: View {
    private let title: String
    private let subtitle: String
    private let content: Content

    init(title: String, subtitle: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(title)
                    .font(Typography.title.weight(.semibold))
                Text(subtitle)
                    .font(Typography.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.xLarge)
            .padding(.top, Spacing.xLarge)
            .padding(.bottom, Spacing.medium)

            Form {
                content
            }
            .formStyle(.grouped)
        }
        .navigationTitle(title)
    }
}

/// A key-cap rendering of a keyboard shortcut, matching the look of macOS menu
/// key equivalents.
struct KeyCapView: View {
    let shortcut: KeyboardShortcut

    var body: some View {
        Text(shortcut.displayString)
            .font(Typography.codeSmall)
            .foregroundStyle(Palette.primaryText)
            .padding(.horizontal, Spacing.small)
            .padding(.vertical, Spacing.xxSmall)
            .background(Palette.elevatedSurface, in: .rect(cornerRadius: Radius.small))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.small)
                    .strokeBorder(Palette.separator, lineWidth: 1)
            )
            .accessibilityLabel("Shortcut \(shortcut.displayString)")
    }
}
