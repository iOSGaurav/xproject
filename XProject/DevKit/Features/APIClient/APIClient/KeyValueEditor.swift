import SwiftUI

/// A reusable editor for a list of toggleable key/value rows (headers, query).
struct KeyValueEditor: View {
    @Binding var items: [KeyValueItem]
    let onAdd: () -> Void
    let onRemove: (KeyValueItem) -> Void
    var keyPlaceholder = "Key"
    var valuePlaceholder = "Value"

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            ForEach($items) { $item in
                HStack(spacing: Spacing.small) {
                    Toggle("Enabled", isOn: $item.isEnabled)
                        .labelsHidden()
                        .toggleStyle(.checkbox)
                    TextField(keyPlaceholder, text: $item.key)
                        .textFieldStyle(.roundedBorder)
                    TextField(valuePlaceholder, text: $item.value)
                        .textFieldStyle(.roundedBorder)
                    Button { onRemove(item) } label: {
                        Image(systemName: "minus.circle")
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(Palette.secondaryText)
                }
            }
            Button("Add Row", systemImage: "plus", action: onAdd)
                .buttonStyle(.borderless)
        }
        .padding(Spacing.large)
    }
}
