import SwiftUI

/// The far-left activity rail that switches between top-level feature sections.
struct FeatureRailView: View {
    @Binding var selection: AppSection
    let notificationCenter: NotificationCenterStore

    var body: some View {
        VStack(spacing: Spacing.xSmall) {
            ForEach(AppSection.allCases) { section in
                button(for: section)
            }
            Spacer()
            NotificationBellButton(store: notificationCenter)
                .padding(.bottom, Spacing.xSmall)
        }
        .padding(.vertical, Spacing.small)
        .frame(width: 76)
        .background(Palette.windowBackground)
    }

    private func button(for section: AppSection) -> some View {
        let isSelected = selection == section
        return Button {
            selection = section
        } label: {
            VStack(spacing: 3) {
                Image(systemName: section.systemImage)
                    .font(.title3)
                Text(section.title)
                    .font(.caption2)
                    .lineLimit(1)
            }
            .frame(width: 64, height: 54)
            .background(
                isSelected ? Palette.selection : Color.clear,
                in: RoundedRectangle(cornerRadius: Radius.medium)
            )
        }
        .buttonStyle(.plain)
        .foregroundStyle(isSelected ? Palette.accent : Palette.secondaryText)
        .help(section.title)
        .accessibilityLabel(section.title)
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
    }
}
