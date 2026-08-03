import SwiftUI

/// A titled, bordered monospaced text editor used for JSON and other source
/// input across the JSON tools.
struct JSONEditorField: View {
    let title: String
    @Binding var text: String
    var minHeight: CGFloat = 220

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text(title)
                .font(Typography.headline)
            TextEditor(text: $text)
                .font(Typography.code)
                .frame(minHeight: minHeight)
                .scrollContentBackground(.hidden)
                .padding(Spacing.xSmall)
                .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
                .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
        }
    }
}

/// A read-only, selectable monospaced output box with a copy affordance.
struct JSONOutputBox: View {
    let text: String
    var minHeight: CGFloat = 220

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ScrollView {
                Text(text.isEmpty ? "—" : text)
                    .font(Typography.code)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.small)
            }
            .frame(minHeight: minHeight)
            .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
            .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))

            CopyButton(value: text)
                .padding(Spacing.small)
        }
    }
}

/// A compact validity indicator for parsed JSON input.
struct ParseStatusLabel: View {
    let result: JSONStore.ParseResult

    var body: some View {
        switch result {
        case .empty:
            EmptyView()
        case .success:
            Label("Valid JSON", systemImage: "checkmark.circle.fill")
                .font(Typography.footnote)
                .foregroundStyle(Palette.success)
        case let .failure(error):
            Label(error.localizedDescription, systemImage: "exclamationmark.triangle.fill")
                .font(Typography.footnote)
                .foregroundStyle(Palette.danger)
        }
    }
}

/// The standard scrolling layout wrapper for a JSON tool's content column.
struct JSONToolLayout<Content: View>: View {
    let tool: JSONTool
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text(tool.title).font(Typography.largeTitle)
                    Text(tool.subtitle).font(Typography.subheadline).foregroundStyle(.secondary)
                }
                content
            }
            .padding(Spacing.xLarge)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
