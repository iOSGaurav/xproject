import SwiftUI

/// The Formatter: pretty-print or minify JSON, optionally sorting keys, with a
/// configurable indent width.
struct JSONFormatterView: View {
    @Bindable var store: JSONStore

    var body: some View {
        JSONToolLayout(tool: .formatter) {
            HStack(alignment: .top, spacing: Spacing.large) {
                JSONEditorField(title: "Input", text: $store.formatterText, minHeight: 440)
                    .frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: Spacing.small) {
                    controls
                    Text("Output").font(Typography.headline)
                    JSONOutputBox(text: output, minHeight: 360)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Toggle("Minify", isOn: $store.formatterMinify)
            Toggle("Sort keys", isOn: $store.formatterSortKeys)
            HStack(spacing: Spacing.small) {
                Text("Indent")
                Picker("Indent", selection: $store.formatterIndent) {
                    Text("2").tag(2)
                    Text("4").tag(4)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 120)
                .disabled(store.formatterMinify)
            }
        }
    }

    private var output: String {
        switch JSONStore.parse(store.formatterText) {
        case .empty:
            return ""
        case let .failure(error):
            return "⚠︎ \(error.localizedDescription)"
        case let .success(value):
            let options = store.formatterMinify
                ? JSONWriter.Options(indent: nil, sortKeys: store.formatterSortKeys)
                : JSONWriter.Options(indent: store.formatterIndent, sortKeys: store.formatterSortKeys)
            return JSONWriter.string(from: value, options: options)
        }
    }
}

#Preview {
    JSONFormatterView(store: JSONStore())
        .frame(width: 900, height: 600)
}
