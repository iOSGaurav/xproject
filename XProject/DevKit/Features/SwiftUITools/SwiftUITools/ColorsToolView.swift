import SwiftUI

/// Displays the design-system color tokens with light and dark swatches.
struct ColorsToolView: View {
    private struct Token: Identifiable {
        let name: String
        let color: Color
        var id: String { name }
    }

    private let tokens: [Token] = [
        Token(name: "primaryText", color: Palette.primaryText),
        Token(name: "secondaryText", color: Palette.secondaryText),
        Token(name: "tertiaryText", color: Palette.tertiaryText),
        Token(name: "windowBackground", color: Palette.windowBackground),
        Token(name: "contentBackground", color: Palette.contentBackground),
        Token(name: "elevatedSurface", color: Palette.elevatedSurface),
        Token(name: "separator", color: Palette.separator),
        Token(name: "accent", color: Palette.accent),
        Token(name: "selection", color: Palette.selection),
        Token(name: "success", color: Palette.success),
        Token(name: "warning", color: Palette.warning),
        Token(name: "danger", color: Palette.danger),
        Token(name: "info", color: Palette.info),
        Token(name: "neutral", color: Palette.neutral),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.small) {
                header
                ForEach(tokens) { token in
                    row(token)
                }
            }
            .padding(Spacing.xLarge)
        }
        .navigationTitle("Colors")
    }

    private var header: some View {
        HStack {
            Text("Token").frame(maxWidth: .infinity, alignment: .leading)
            Text("Light").frame(width: 90)
            Text("Dark").frame(width: 90)
        }
        .font(Typography.caption.weight(.semibold))
        .foregroundStyle(Palette.secondaryText)
        .textCase(.uppercase)
    }

    private func row(_ token: Token) -> some View {
        HStack(spacing: Spacing.medium) {
            Button {
                Clipboard.copy("Palette.\(token.name)")
            } label: {
                Text("Palette.\(token.name)")
                    .font(Typography.code)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Copy Palette.\(token.name)")

            swatch(token.color).environment(\.colorScheme, .light)
            swatch(token.color).environment(\.colorScheme, .dark)
        }
        .padding(.vertical, Spacing.xxSmall)
    }

    private func swatch(_ color: Color) -> some View {
        RoundedRectangle(cornerRadius: Radius.small)
            .fill(color)
            .frame(width: 90, height: 32)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.small)
                    .strokeBorder(Palette.separator, lineWidth: 1)
            )
    }
}
