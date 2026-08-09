import SwiftUI

/// Shows the live accessibility-related environment values the app currently
/// observes — useful for confirming the app reacts to system settings.
struct SystemStatusView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.accessibilityInvertColors) private var invertColors
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        List {
            Section("Assistive Technologies") {
                boolRow("VoiceOver", voiceOver, systemImage: "person.wave.2")
            }

            Section("Motion & Transparency") {
                boolRow("Reduce Motion", reduceMotion, systemImage: "figure.walk.motion")
                boolRow("Reduce Transparency", reduceTransparency, systemImage: "square.on.square.dashed")
            }

            Section("Color & Contrast") {
                boolRow("Increased Contrast", contrast == .increased, systemImage: "circle.lefthalf.filled")
                boolRow("Differentiate Without Color", differentiateWithoutColor, systemImage: "eye.trianglebadge.exclamationmark")
                boolRow("Invert Colors", invertColors, systemImage: "circle.righthalf.filled")
                valueRow("Color Scheme", colorScheme == .dark ? "Dark" : "Light", systemImage: "moon")
            }

            Section("Text & Layout") {
                valueRow("Dynamic Type", String(describing: dynamicTypeSize), systemImage: "textformat.size")
                valueRow("Layout Direction", layoutDirection == .rightToLeft ? "Right-to-Left" : "Left-to-Right", systemImage: "text.alignleft")
            }
        }
        .navigationTitle("System Status")
    }

    private func boolRow(_ label: String, _ isOn: Bool, systemImage: String) -> some View {
        HStack {
            Label(label, systemImage: systemImage)
            Spacer()
            Badge(isOn ? "On" : "Off", tint: isOn ? Palette.success : Palette.neutral)
        }
    }

    private func valueRow(_ label: String, _ value: String, systemImage: String) -> some View {
        HStack {
            Label(label, systemImage: systemImage)
            Spacer()
            Text(value).foregroundStyle(Palette.secondaryText)
        }
    }
}
