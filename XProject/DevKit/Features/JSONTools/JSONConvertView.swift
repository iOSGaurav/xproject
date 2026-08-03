import SwiftUI

/// The Convert tool: translate between JSON and YAML / XML / CSV in either
/// direction. Conversion runs live as the input changes.
struct JSONConvertView: View {
    @Bindable var store: JSONStore

    private var inputTitle: String {
        store.convertDirection == .fromJSON ? "JSON" : store.convertFormat.title
    }

    private var outputTitle: String {
        store.convertDirection == .fromJSON ? store.convertFormat.title : "JSON"
    }

    var body: some View {
        JSONToolLayout(tool: .convert) {
            controls
            HStack(alignment: .top, spacing: Spacing.large) {
                JSONEditorField(title: inputTitle, text: $store.convertText, minHeight: 420)
                    .frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    Text(outputTitle).font(Typography.headline)
                    JSONOutputBox(text: output, minHeight: 420)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var controls: some View {
        HStack(spacing: Spacing.large) {
            Picker("Format", selection: $store.convertFormat) {
                ForEach(ConversionFormat.allCases) { format in
                    Text(format.title).tag(format)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 220)

            Picker("Direction", selection: $store.convertDirection) {
                Text("JSON → \(store.convertFormat.title)").tag(ConversionDirection.fromJSON)
                Text("\(store.convertFormat.title) → JSON").tag(ConversionDirection.toJSON)
            }
            .pickerStyle(.segmented)
        }
    }

    private var output: String {
        let trimmed = store.convertText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        do {
            return try JSONConversion.convert(
                store.convertText,
                format: store.convertFormat,
                direction: store.convertDirection
            )
        } catch let error as JSONParseError {
            return "⚠︎ \(error.localizedDescription)"
        } catch let error as ConversionError {
            return "⚠︎ \(error.message)"
        } catch {
            return "⚠︎ \(error.localizedDescription)"
        }
    }
}

#Preview {
    JSONConvertView(store: JSONStore())
        .frame(width: 900, height: 600)
}
