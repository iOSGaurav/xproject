import SwiftUI

/// The Editor: an editable JSON buffer with live validation and one-tap
/// formatting.
struct JSONEditorView: View {
    @Bindable var store: JSONStore

    private var parseResult: JSONStore.ParseResult {
        JSONStore.parse(store.editorText)
    }

    private var isValid: Bool {
        if case .success = parseResult { return true }
        return false
    }

    var body: some View {
        JSONToolLayout(tool: .editor) {
            HStack(spacing: Spacing.small) {
                ParseStatusLabel(result: parseResult)
                Spacer()
                Button("Format") { rewrite(options: .pretty) }
                    .disabled(!isValid)
                Button("Minify") { rewrite(options: .minified) }
                    .disabled(!isValid)
                CopyButton(value: store.editorText)
            }
            JSONEditorField(title: "JSON", text: $store.editorText, minHeight: 460)
        }
    }

    private func rewrite(options: JSONWriter.Options) {
        guard case let .success(value) = parseResult else { return }
        store.editorText = JSONWriter.string(from: value, options: options)
    }
}

#Preview {
    JSONEditorView(store: JSONStore())
        .frame(width: 800, height: 600)
}
