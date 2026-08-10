import SwiftUI

/// The Editor: an editable JSON buffer with live validation and one-tap
/// formatting.
struct JSONEditorView: View {
    @Bindable var store: JSONStore
    @Environment(\.toastCenter) private var toast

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
                if !isValid {
                    Button("Fix JSON", systemImage: "bandage") { fix() }
                        .buttonStyle(.borderedProminent)
                }
                Button("Format") { rewrite(options: .pretty) }
                    .disabled(!isValid)
                Button("Minify") { rewrite(options: .minified) }
                    .disabled(!isValid)
                CopyButton(value: store.editorText)
            }
            CodeEditor(text: $store.editorText, highlightsJSON: true)
                .frame(minHeight: 460)
                .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
        }
    }

    private func rewrite(options: JSONWriter.Options) {
        guard case let .success(value) = parseResult else { return }
        store.editorText = JSONWriter.string(from: value, options: options)
    }

    /// Repairs common JSON mistakes; pretty-prints the result if it parses.
    private func fix() {
        let repaired = JSONRepair.repair(store.editorText)
        if case let .success(value) = JSONStore.parse(repaired) {
            store.editorText = JSONWriter.string(from: value, options: .pretty)
            toast.show("Fixed and formatted JSON")
        } else {
            store.editorText = repaired
            toast.show("Repaired what I could — some issues remain", systemImage: "exclamationmark.triangle.fill", tint: .warning)
        }
    }
}

#Preview {
    JSONEditorView(store: JSONStore())
        .frame(width: 800, height: 600)
}
