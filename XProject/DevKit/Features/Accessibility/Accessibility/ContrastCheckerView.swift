import SwiftUI

/// Checks any two colors against the WCAG contrast thresholds, live.
struct ContrastCheckerView: View {
    @State private var foreground: Color = .black
    @State private var background: Color = .white

    private var result: ContrastResult? {
        ColorResolver.contrast(foreground: foreground, background: background)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xLarge) {
                pickers
                preview
                if let result {
                    ratioHeadline(result)
                    checklist(result)
                } else {
                    Text("These colors can’t be resolved to sRGB.")
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .padding(Spacing.xLarge)
            .frame(maxWidth: 640, alignment: .leading)
        }
        .navigationTitle("Contrast Checker")
    }

    private var pickers: some View {
        HStack(spacing: Spacing.xLarge) {
            ColorPicker("Foreground", selection: $foreground, supportsOpacity: false)
            ColorPicker("Background", selection: $background, supportsOpacity: false)
            Button("Swap", systemImage: "arrow.left.arrow.right") {
                swap(&foreground, &background)
            }
            .buttonStyle(.borderless)
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text("Aa")
                .font(.system(size: 48, weight: .semibold))
                .foregroundStyle(foreground)
            Text("The quick brown fox jumps over the lazy dog.")
                .font(.body)
                .foregroundStyle(foreground)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.xLarge)
        .background(background, in: .rect(cornerRadius: Radius.large))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.large)
                .strokeBorder(Palette.separator, lineWidth: 1)
        )
    }

    private func ratioHeadline(_ result: ContrastResult) -> some View {
        HStack(spacing: Spacing.medium) {
            Text(result.formattedRatio)
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
            Badge(result.grade, tint: result.passesAANormal ? Palette.success : (result.passesAALarge ? Palette.warning : Palette.danger))
            Spacer()
        }
    }

    private func checklist(_ result: ContrastResult) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            SectionHeader("WCAG Conformance")
            criterion("Normal text — AA (4.5:1)", result.passesAANormal)
            criterion("Normal text — AAA (7:1)", result.passesAAANormal)
            criterion("Large text — AA (3:1)", result.passesAALarge)
            criterion("Large text — AAA (4.5:1)", result.passesAAALarge)
            criterion("UI components & graphics (3:1)", result.passesUIComponents)
        }
    }

    private func criterion(_ label: String, _ passes: Bool) -> some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: passes ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(passes ? Palette.success : Palette.danger)
            Text(label)
            Spacer()
            Text(passes ? "Pass" : "Fail")
                .font(Typography.footnote.weight(.medium))
                .foregroundStyle(passes ? Palette.success : Palette.danger)
        }
    }
}
