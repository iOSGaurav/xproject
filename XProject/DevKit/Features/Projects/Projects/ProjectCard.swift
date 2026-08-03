import SwiftUI

/// A dashboard card summarizing a project: kind, name, health, and recency.
public struct ProjectCard: View {
    private let project: Project
    private let onSelect: () -> Void

    public init(project: Project, onSelect: @escaping () -> Void) {
        self.project = project
        self.onSelect = onSelect
    }

    public var body: some View {
        Button(action: onSelect) {
            GlassCard {
                VStack(alignment: .leading, spacing: Spacing.small) {
                    HStack(spacing: Spacing.small) {
                        Image(systemName: project.kind.systemImage)
                            .foregroundStyle(Palette.accent)
                        Text(project.name)
                            .font(Typography.headline)
                            .lineLimit(1)
                        Spacer()
                        if project.isFavorite {
                            Image(systemName: "star.fill")
                                .foregroundStyle(Palette.warning)
                                .accessibilityLabel("Favorite")
                        }
                    }

                    if !project.summary.isEmpty {
                        Text(project.summary)
                            .font(Typography.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    HStack {
                        StatusBadge(project.health)
                        Spacer()
                        if let lastOpenedAt = project.lastOpenedAt {
                            Text(lastOpenedAt, format: .relative(presentation: .named))
                                .font(Typography.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(project.name), \(project.kind.displayName), health \(project.health.rawValue)")
    }
}
