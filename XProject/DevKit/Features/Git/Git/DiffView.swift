import SwiftUI

/// Renders a parsed ``GitDiff`` as a scrollable, syntax-neutral unified diff
/// with gutter line numbers and add/delete coloring.
public struct DiffView: View {
    private let diff: GitDiff

    public init(diff: GitDiff) {
        self.diff = diff
    }

    public var body: some View {
        if diff.isEmpty {
            EmptyStateView(
                title: "No Changes",
                systemImage: "text.alignleft",
                message: "There is nothing to show for this selection."
            )
        } else {
            ScrollView([.vertical, .horizontal]) {
                VStack(alignment: .leading, spacing: Spacing.large) {
                    ForEach(diff.files) { file in
                        fileView(file)
                    }
                }
                .padding(Spacing.medium)
            }
        }
    }

    private func fileView(_ file: GitFileDiff) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Spacing.small) {
                Image(systemName: "doc.text")
                Text(file.displayPath)
                    .font(Typography.codeSmall.weight(.semibold))
                Spacer(minLength: Spacing.large)
                Text("+\(file.additions)")
                    .foregroundStyle(Palette.success)
                Text("−\(file.deletions)")
                    .foregroundStyle(Palette.danger)
            }
            .font(Typography.codeSmall)
            .padding(Spacing.small)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.contentBackground)

            if file.isBinary {
                Text("Binary file not shown")
                    .font(Typography.codeSmall)
                    .foregroundStyle(.secondary)
                    .padding(Spacing.small)
            } else {
                ForEach(file.hunks) { hunk in
                    hunkView(hunk)
                }
            }
        }
        .clipShape(.rect(cornerRadius: Radius.small))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.small)
                .stroke(Palette.separator, lineWidth: 1)
        )
    }

    private func hunkView(_ hunk: GitHunk) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(hunk.header)
                .font(Typography.codeSmall)
                .foregroundStyle(Palette.info)
                .padding(.horizontal, Spacing.small)
                .padding(.vertical, Spacing.xxSmall)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.info.opacity(0.08))

            ForEach(hunk.lines) { line in
                lineView(line)
            }
        }
    }

    private func lineView(_ line: GitLine) -> some View {
        HStack(spacing: 0) {
            gutter(line.oldLineNumber)
            gutter(line.newLineNumber)
            Text(prefix(for: line.kind) + line.content)
                .font(Typography.codeSmall)
                .padding(.leading, Spacing.xSmall)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
        }
        .background(background(for: line.kind))
    }

    private func gutter(_ number: Int?) -> some View {
        Text(number.map(String.init) ?? "")
            .font(Typography.codeSmall)
            .foregroundStyle(.tertiary)
            .frame(width: 44, alignment: .trailing)
            .padding(.trailing, Spacing.xSmall)
    }

    private func prefix(for kind: GitLineKind) -> String {
        switch kind {
        case .addition: "+"
        case .deletion: "-"
        case .context: " "
        }
    }

    private func background(for kind: GitLineKind) -> Color {
        switch kind {
        case .addition: Palette.success.opacity(0.12)
        case .deletion: Palette.danger.opacity(0.12)
        case .context: Color.clear
        }
    }
}
