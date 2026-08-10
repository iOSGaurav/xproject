import SwiftUI

/// The Schema Validation tool: validate a JSON document against a JSON Schema
/// (subset) and list any violations by path.
struct JSONSchemaView: View {
    @Bindable var store: JSONStore
    @Environment(\.toastCenter) private var toast

    var body: some View {
        JSONToolLayout(tool: .schema) {
            HStack {
                Spacer()
                Button("Generate Schema from Document", systemImage: "wand.and.stars", action: generateSchema)
            }
            HStack(alignment: .top, spacing: Spacing.large) {
                JSONEditorField(title: "Document", text: $store.schemaSubjectText, minHeight: 300)
                    .frame(maxWidth: .infinity)
                JSONEditorField(title: "Schema", text: $store.schemaText, minHeight: 300)
                    .frame(maxWidth: .infinity)
            }
            Text("Result").font(Typography.headline)
            result
        }
    }

    private func generateSchema() {
        if case let .success(value) = JSONStore.parse(store.schemaSubjectText) {
            store.schemaText = JSONSchemaGenerator.generate(from: value)
            toast.show("Generated JSON Schema")
        } else {
            toast.show("Enter valid JSON in the Document first", systemImage: "exclamationmark.triangle.fill", tint: .warning)
        }
    }

    @ViewBuilder
    private var result: some View {
        let subject = JSONStore.parse(store.schemaSubjectText)
        let schema = JSONStore.parse(store.schemaText)
        switch (subject, schema) {
        case let (.failure(error), _):
            labeled("Document error") { ParseStatusLabel(result: .failure(error)) }
        case let (_, .failure(error)):
            labeled("Schema error") { ParseStatusLabel(result: .failure(error)) }
        case let (.success(value), .success(schemaValue)):
            issues(for: value, schema: schemaValue)
        default:
            hint("Provide both a document and a schema.")
        }
    }

    @ViewBuilder
    private func issues(for value: JSONValue, schema: JSONValue) -> some View {
        let issues = JSONSchemaValidator.validate(value, against: schema)
        if issues.isEmpty {
            Label("Document is valid against the schema.", systemImage: "checkmark.seal.fill")
                .foregroundStyle(Palette.success)
        } else {
            VStack(alignment: .leading, spacing: Spacing.small) {
                ForEach(issues) { issue in
                    HStack(alignment: .top, spacing: Spacing.small) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Palette.danger)
                        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                            Text(issue.path).font(Typography.codeSmall).foregroundStyle(Palette.accent)
                            Text(issue.message).font(Typography.footnote)
                        }
                    }
                    .padding(Spacing.small)
                    .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
                }
            }
        }
    }

    private func labeled(_ title: String, @ViewBuilder content: () -> some View) -> some View {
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
    JSONSchemaView(store: JSONStore())
        .frame(width: 900, height: 600)
}
