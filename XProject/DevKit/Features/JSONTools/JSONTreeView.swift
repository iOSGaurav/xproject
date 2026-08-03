import SwiftUI

/// A collapsible, syntax-colored tree rendering of a ``JSONValue``.
///
/// Tapping any row reports its path through `selectedPath`, which the Viewer
/// inspector uses to show the selected node's location and type.
struct JSONTreeView: View {
    let root: JSONValue
    @Binding var selectedPath: String?

    var body: some View {
        ScrollView([.vertical, .horizontal]) {
            JSONTreeNode(
                label: "root",
                value: root,
                path: "$",
                selectedPath: $selectedPath,
                initiallyExpanded: true
            )
            .padding(Spacing.small)
        }
        .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
        .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
    }
}

/// One node (and its expandable subtree) in the JSON tree.
private struct JSONTreeNode: View {
    let label: String
    let value: JSONValue
    let path: String
    @Binding var selectedPath: String?
    @State private var isExpanded: Bool

    init(
        label: String,
        value: JSONValue,
        path: String,
        selectedPath: Binding<String?>,
        initiallyExpanded: Bool = false
    ) {
        self.label = label
        self.value = value
        self.path = path
        _selectedPath = selectedPath
        _isExpanded = State(initialValue: initiallyExpanded)
    }

    private var isContainer: Bool {
        switch value {
        case .object(let m): !m.isEmpty
        case .array(let a): !a.isEmpty
        default: false
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            row
            if isExpanded, isContainer {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(children, id: \.path) { child in
                        JSONTreeNode(
                            label: child.label,
                            value: child.value,
                            path: child.path,
                            selectedPath: $selectedPath
                        )
                    }
                }
                .padding(.leading, Spacing.large)
            }
        }
    }

    private var row: some View {
        HStack(spacing: Spacing.xSmall) {
            if isContainer {
                Button {
                    isExpanded.toggle()
                } label: {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(width: 12)
                }
                .buttonStyle(.plain)
            } else {
                Spacer().frame(width: 12)
            }

            Button {
                selectedPath = path
            } label: {
                content
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 1)
        .padding(.horizontal, Spacing.xSmall)
        .background(
            selectedPath == path ? Palette.selection : .clear,
            in: .rect(cornerRadius: Radius.small)
        )
    }

    private var content: some View {
        HStack(spacing: Spacing.xSmall) {
            Text(label)
                .font(Typography.codeSmall)
                .foregroundStyle(Palette.accent)
            switch value {
            case .object, .array:
                Text(value.previewText)
                    .font(Typography.codeSmall)
                    .foregroundStyle(.secondary)
            default:
                Text(value.previewText)
                    .font(Typography.codeSmall)
                    .foregroundStyle(color(for: value))
            }
        }
    }

    private func color(for value: JSONValue) -> Color {
        switch value {
        case .string: Palette.success
        case .number: Palette.info
        case .bool: Palette.warning
        case .null: Palette.neutral
        default: Palette.primaryText
        }
    }

    private var children: [(label: String, value: JSONValue, path: String)] {
        switch value {
        case let .object(members):
            return members.map { member in
                let suffix = isBareIdentifier(member.key) ? ".\(member.key)" : "['\(member.key)']"
                return (member.key, member.value, path + suffix)
            }
        case let .array(elements):
            return elements.enumerated().map { offset, element in
                ("[\(offset)]", element, "\(path)[\(offset)]")
            }
        default:
            return []
        }
    }

    private func isBareIdentifier(_ name: String) -> Bool {
        !name.isEmpty && name.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" }
    }
}
