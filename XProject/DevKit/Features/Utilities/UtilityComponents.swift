import SwiftUI

/// A borderless button that copies a string to the pasteboard.
struct CopyButton: View {
    let value: String

    var body: some View {
        Button {
            Clipboard.copy(value)
        } label: {
            Image(systemName: "doc.on.doc")
        }
        .buttonStyle(.borderless)
        .help("Copy to clipboard")
        .disabled(value.isEmpty)
    }
}

/// A read-only, selectable monospaced result box with a copy affordance.
struct ResultField: View {
    let value: String
    var isMultiline = false

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.small) {
            Text(value.isEmpty ? "—" : value)
                .font(Typography.code)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(isMultiline ? nil : 1)
                .truncationMode(.middle)
            CopyButton(value: value)
        }
        .padding(Spacing.small)
        .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
    }
}

/// A titled section wrapper used to give each utility a consistent layout.
struct UtilityLayout<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text(title).font(Typography.largeTitle)
                    Text(subtitle).font(Typography.subheadline).foregroundStyle(.secondary)
                }
                content
            }
            .padding(Spacing.xLarge)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
