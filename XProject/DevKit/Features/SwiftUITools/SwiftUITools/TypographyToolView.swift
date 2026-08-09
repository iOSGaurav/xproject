import SwiftUI

/// Shows the typographic scale, with a Dynamic Type control that scales the
/// samples live.
struct TypographyToolView: View {
    @State private var dynamicSize: DynamicTypeSize = .large

    private struct Style: Identifiable {
        let name: String
        let font: Font
        var id: String { name }
    }

    private let styles: [Style] = [
        Style(name: "largeTitle", font: Typography.largeTitle),
        Style(name: "title", font: Typography.title),
        Style(name: "headline", font: Typography.headline),
        Style(name: "body", font: Typography.body),
        Style(name: "callout", font: Typography.callout),
        Style(name: "subheadline", font: Typography.subheadline),
        Style(name: "footnote", font: Typography.footnote),
        Style(name: "caption", font: Typography.caption),
        Style(name: "code", font: Typography.code),
        Style(name: "codeSmall", font: Typography.codeSmall),
    ]

    private let sizes = Array(DynamicTypeSize.allCases)

    var body: some View {
        VStack(spacing: 0) {
            control
            Divider()
            samples
        }
        .navigationTitle("Typography")
    }

    private var control: some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "textformat.size.smaller")
            Slider(
                value: Binding(
                    get: { Double(sizes.firstIndex(of: dynamicSize) ?? 0) },
                    set: { dynamicSize = sizes[Int($0.rounded())] }
                ),
                in: 0 ... Double(sizes.count - 1),
                step: 1
            )
            Image(systemName: "textformat.size.larger")
            Text(String(describing: dynamicSize))
                .font(Typography.caption)
                .foregroundStyle(Palette.secondaryText)
                .frame(width: 140, alignment: .leading)
        }
        .padding(Spacing.large)
    }

    private var samples: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                ForEach(styles) { style in
                    VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                        Text("Typography.\(style.name)")
                            .font(Typography.codeSmall)
                            .foregroundStyle(Palette.tertiaryText)
                        Text("The quick brown fox jumps over the lazy dog")
                            .font(style.font)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(Spacing.xLarge)
            .dynamicTypeSize(dynamicSize)
        }
    }
}
