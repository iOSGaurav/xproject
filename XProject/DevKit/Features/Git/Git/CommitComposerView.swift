import SwiftUI

/// The commit message composer, supporting both free-form and structured
/// Conventional Commit entry.
public struct CommitComposerView: View {
    @Bindable private var store: GitStore

    public init(store: GitStore) {
        self.store = store
    }

    private var stagedCount: Int {
        store.status.value?.stagedChanges.count ?? 0
    }

    private var canCommit: Bool {
        stagedCount > 0 && !store.effectiveCommitMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack {
                SectionHeader("Commit", systemImage: "checkmark.seal")
                Spacer()
                Toggle("Conventional", isOn: $store.useConventionalCommit)
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }

            if store.useConventionalCommit {
                conventionalFields
            } else {
                TextEditor(text: $store.plainCommitMessage)
                    .font(Typography.code)
                    .frame(minHeight: 80)
                    .overlay(alignment: .topLeading) {
                        if store.plainCommitMessage.isEmpty {
                            Text("Commit message")
                                .foregroundStyle(.tertiary)
                                .padding(.horizontal, Spacing.xSmall)
                                .padding(.vertical, Spacing.xxSmall)
                                .allowsHitTesting(false)
                        }
                    }
            }

            HStack {
                Text("\(stagedCount) staged")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    Task { await store.commit() }
                } label: {
                    Label("Commit", systemImage: "checkmark")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canCommit)
            }
        }
        .padding(Spacing.small)
    }

    private var conventionalFields: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack(spacing: Spacing.small) {
                Picker("Type", selection: $store.conventionalCommit.type) {
                    ForEach(ConventionalCommitType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .labelsHidden()
                .frame(width: 120)

                TextField("scope", text: Binding(
                    get: { store.conventionalCommit.scope ?? "" },
                    set: { store.conventionalCommit.scope = $0.isEmpty ? nil : $0 }
                ))
                .frame(width: 120)

                Toggle("Breaking", isOn: $store.conventionalCommit.isBreaking)
                    .controlSize(.small)
            }

            TextField("Summary", text: $store.conventionalCommit.summary)

            TextField("Body (optional)", text: $store.conventionalCommit.body, axis: .vertical)
                .lineLimit(2...5)

            Text(store.conventionalCommit.formatted())
                .font(Typography.codeSmall)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .truncationMode(.middle)
        }
    }
}
