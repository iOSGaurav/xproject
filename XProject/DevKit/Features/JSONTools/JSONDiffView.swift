import SwiftUI

/// The Diff tool: compare two JSON documents and list structural differences by
/// path.
struct JSONDiffView: View {
    @Bindable var store: JSONStore

    var body: some View {
        JSONToolLayout(tool: .diff) {
            HStack(alignment: .top, spacing: Spacing.large) {
                JSONEditorField(title: "Left", text: $store.diffLeftText, minHeight: 300)
                    .frame(maxWidth: .infinity)
                JSONEditorField(title: "Right", text: $store.diffRightText, minHeight: 300)
                    .frame(maxWidth: .infinity)
            }
            Text("Differences").font(Typography.headline)
            result
        }
    }

    @ViewBuilder
    private var result: some View {
        let left = JSONStore.parse(store.diffLeftText)
        let right = JSONStore.parse(store.diffRightText)
        switch (left, right) {
        case let (.failure(error), _):
            labeled("Left error") { ParseStatusLabel(result: .failure(error)) }
        case let (_, .failure(error)):
            labeled("Right error") { ParseStatusLabel(result: .failure(error)) }
        case let (.success(l), .success(r)):
            entries(JSONDiffEngine.diff(l, r))
        default:
            hint("Provide JSON on both sides to compare.")
        }
    }

    @ViewBuilder
    private func entries(_ entries: [JSONDiffEntry]) -> some View {
        if entries.isEmpty {
            Label("The documents are identical.", systemImage: "equal.circle.fill")
                .foregroundStyle(Palette.success)
        } else {
            VStack(alignment: .leading, spacing: Spacing.small) {
                ForEach(entries) { entry in
                    HStack(alignment: .top, spacing: Spacing.small) {
                        Text(entry.kind.label)
                            .font(Typography.caption)
                            .foregroundStyle(color(for: entry.kind))
                            .frame(width: 64, alignment: .leading)
                        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                            Text(entry.path).font(Typography.codeSmall).foregroundStyle(Palette.accent)
                            detail(for: entry.kind)
                        }
                    }
                    .padding(Spacing.small)
                    .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
                }
            }
        }
    }

    @ViewBuilder
    private func detail(for kind: JSONDiffEntry.Kind) -> some View {
        switch kind {
        case let .added(value):
            Text(preview(value)).font(Typography.code).foregroundStyle(Palette.success)
        case let .removed(value):
            Text(preview(value)).font(Typography.code).foregroundStyle(Palette.danger)
        case let .changed(old, new):
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("− \(preview(old))").font(Typography.code).foregroundStyle(Palette.danger)
                Text("+ \(preview(new))").font(Typography.code).foregroundStyle(Palette.success)
            }
        }
    }

    private func preview(_ value: JSONValue) -> String {
        JSONWriter.string(from: value, options: .minified)
    }

    private func color(for kind: JSONDiffEntry.Kind) -> Color {
        switch kind {
        case .added: Palette.success
        case .removed: Palette.danger
        case .changed: Palette.warning
        }
    }

    private func labeled<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(title).font(Typography.caption).foregroundStyle(.secondary)
            content()
        }
    }

    private func hint(_ message: String) -> some View {
        Text(message).font(Typography.footnote).foregroundStyle(.secondary)
    }
}

#Preview {
    JSONDiffView(store: JSONStore())
        .frame(width: 900, height: 600)
}
