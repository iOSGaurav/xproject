import SwiftUI

/// A live canvas that renders a sample component gallery under adjustable
/// environment conditions — color scheme, Dynamic Type, and layout direction —
/// so design-system components can be checked without rebuilding.
struct PreviewCanvasView: View {
    @State private var colorScheme: ColorScheme = .light
    @State private var dynamicSize: DynamicTypeSize = .large
    @State private var rightToLeft = false

    private let sizes = Array(DynamicTypeSize.allCases)

    var body: some View {
        VStack(spacing: 0) {
            controls
            Divider()
            canvas
        }
        .navigationTitle("Preview Canvas")
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Picker("Appearance", selection: $colorScheme) {
                Text("Light").tag(ColorScheme.light)
                Text("Dark").tag(ColorScheme.dark)
            }
            .pickerStyle(.segmented)
            .fixedSize()

            HStack(spacing: Spacing.small) {
                Text("Dynamic Type").font(Typography.caption).foregroundStyle(Palette.secondaryText)
                Slider(
                    value: Binding(
                        get: { Double(sizes.firstIndex(of: dynamicSize) ?? 0) },
                        set: { dynamicSize = sizes[Int($0.rounded())] }
                    ),
                    in: 0 ... Double(sizes.count - 1),
                    step: 1
                )
                Text(String(describing: dynamicSize))
                    .font(Typography.caption.monospacedDigit())
                    .frame(width: 130, alignment: .leading)
            }

            Toggle("Right-to-Left Layout", isOn: $rightToLeft)
                .toggleStyle(.switch)
        }
        .padding(Spacing.large)
    }

    private var canvas: some View {
        ScrollView {
            sampleGallery
                .padding(Spacing.xLarge)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .environment(\.colorScheme, colorScheme)
                .environment(\.layoutDirection, rightToLeft ? .rightToLeft : .leftToRight)
                .dynamicTypeSize(dynamicSize)
        }
        .background(canvasBackground)
    }

    private var canvasBackground: Color {
        colorScheme == .dark ? Color(white: 0.12) : Color(white: 0.96)
    }

    private var sampleGallery: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text("Sample Card").font(Typography.title.weight(.semibold))
                Text("A gallery of design-system components rendered under the selected conditions.")
                    .font(Typography.body)
                    .foregroundStyle(Palette.secondaryText)
            }

            HStack(spacing: Spacing.small) {
                Badge("Swift 6")
                Badge("Ready", systemImage: "checkmark.circle", tint: Palette.success)
                Badge("3 issues", systemImage: "exclamationmark.triangle", tint: Palette.warning)
            }

            HStack(spacing: Spacing.medium) {
                Button("Primary") {}.buttonStyle(.borderedProminent)
                Button("Secondary") {}.buttonStyle(.bordered)
                Button("Plain") {}.buttonStyle(.plain)
            }

            Toggle("Enable feature", isOn: .constant(true)).toggleStyle(.switch).fixedSize()

            ProgressView(value: 0.6) { Text("Progress").font(Typography.caption) }
        }
        .padding(Spacing.xLarge)
        .frame(maxWidth: 460, alignment: .leading)
        .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.large))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.large)
                .strokeBorder(Palette.separator, lineWidth: 1)
        )
    }
}
