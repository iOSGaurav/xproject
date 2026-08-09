import SwiftUI

/// Visualizes the spacing and corner-radius scales.
struct SpacingToolView: View {
    private let spacings: [(name: String, value: CGFloat)] = [
        ("xxSmall", Spacing.xxSmall), ("xSmall", Spacing.xSmall), ("small", Spacing.small),
        ("medium", Spacing.medium), ("large", Spacing.large), ("xLarge", Spacing.xLarge),
        ("xxLarge", Spacing.xxLarge), ("xxxLarge", Spacing.xxxLarge),
    ]

    private let radii: [(name: String, value: CGFloat)] = [
        ("small", Radius.small), ("medium", Radius.medium), ("large", Radius.large),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xLarge) {
                section("Spacing") {
                    ForEach(spacings, id: \.name) { item in
                        HStack(spacing: Spacing.medium) {
                            label(item.name, value: item.value)
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Palette.accent)
                                .frame(width: item.value, height: 18)
                            Spacer()
                        }
                    }
                }

                section("Radius") {
                    HStack(spacing: Spacing.large) {
                        ForEach(radii, id: \.name) { item in
                            VStack(spacing: Spacing.xSmall) {
                                RoundedRectangle(cornerRadius: item.value)
                                    .fill(Palette.accent.opacity(0.2))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: item.value)
                                            .strokeBorder(Palette.accent, lineWidth: 2)
                                    )
                                    .frame(width: 72, height: 72)
                                label(item.name, value: item.value)
                            }
                        }
                    }
                }
            }
            .padding(Spacing.xLarge)
        }
        .navigationTitle("Spacing & Radius")
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            SectionHeader(title)
            content()
        }
    }

    private func label(_ name: String, value: CGFloat) -> some View {
        HStack(spacing: Spacing.xSmall) {
            Text(name).font(Typography.code)
            Text("\(Int(value))pt").font(Typography.codeSmall).foregroundStyle(Palette.tertiaryText)
        }
        .frame(width: 140, alignment: .leading)
    }
}
