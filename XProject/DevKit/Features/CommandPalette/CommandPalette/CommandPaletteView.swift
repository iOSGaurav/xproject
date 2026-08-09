import SwiftUI

/// The overlay entry point mounted by the app shell. Renders the palette above
/// all content when presented, with a dimmed, tap-to-dismiss backdrop.
public struct CommandPaletteOverlay: View {
    @Bindable private var store: CommandPaletteStore

    public init(store: CommandPaletteStore) {
        self.store = store
    }

    public var body: some View {
        ZStack {
            if store.isPresented {
                Color.black.opacity(0.18)
                    .ignoresSafeArea()
                    .onTapGesture { store.dismiss() }
                    .transition(.opacity)

                CommandPaletteView(store: store)
                    .transition(.scale(scale: 0.98).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.12), value: store.isPresented)
    }
}

/// The command palette panel: a focused search field above grouped, keyboard
/// navigable results.
struct CommandPaletteView: View {
    @Bindable var store: CommandPaletteStore
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            searchField
            Divider()
            results
            Divider()
            footer
        }
        .frame(width: 620)
        .frame(maxHeight: 460)
        .background(.regularMaterial, in: .rect(cornerRadius: Radius.large))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.large)
                .strokeBorder(Palette.separator, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.25), radius: 30, y: 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 120)
        .onKeyPress(.upArrow) { store.moveSelection(by: -1); return .handled }
        .onKeyPress(.downArrow) { store.moveSelection(by: 1); return .handled }
        .onKeyPress(.escape) { store.dismiss(); return .handled }
        .onAppear { isFieldFocused = true }
        .onChange(of: store.query) { _, _ in store.resetSelection() }
    }

    private var searchField: some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Palette.secondaryText)
            TextField("Search commands, projects, and actions…", text: $store.query)
                .textFieldStyle(.plain)
                .font(Typography.title)
                .focused($isFieldFocused)
                .onSubmit { Task { await store.executeSelected() } }
        }
        .padding(Spacing.large)
    }

    @ViewBuilder
    private var results: some View {
        if store.isEmpty {
            EmptyStateView(
                title: "No Results",
                systemImage: "magnifyingglass",
                message: store.query.isEmpty
                    ? "Start typing to search commands."
                    : "No commands match “\(store.query)”."
            )
            .frame(maxWidth: .infinity, minHeight: 160)
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: Spacing.large) {
                        ForEach(store.groupedResults) { group in
                            groupSection(group)
                        }
                    }
                    .padding(Spacing.small)
                }
                .onChange(of: store.selectedIndex) { _, _ in
                    guard let selected = store.selectedCommand else { return }
                    withAnimation(.easeOut(duration: 0.1)) {
                        proxy.scrollTo(selected.id, anchor: .center)
                    }
                }
            }
        }
    }

    private func groupSection(_ group: PaletteResultGroup) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            SectionHeader(group.group.title, systemImage: group.group.systemImage)
                .padding(.horizontal, Spacing.small)
            ForEach(group.commands) { command in
                CommandRow(command: command, isSelected: command.id == store.selectedCommand?.id)
                    .id(command.id)
                    .onTapGesture { Task { await store.execute(command) } }
                    .onHover { hovering in if hovering { store.select(command) } }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: Spacing.medium) {
            hint("↑↓", "Navigate")
            hint("↵", "Run")
            hint("esc", "Close")
            Spacer()
            Text("\(store.orderedCommands.count) results")
                .font(Typography.caption)
                .foregroundStyle(Palette.tertiaryText)
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.small)
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: Spacing.xSmall) {
            Text(key)
                .font(Typography.codeSmall)
                .padding(.horizontal, Spacing.xSmall)
                .padding(.vertical, 1)
                .background(Palette.elevatedSurface, in: .rect(cornerRadius: Radius.small))
            Text(label)
                .font(Typography.caption)
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

/// A single result row in the palette.
private struct CommandRow: View {
    let command: PaletteCommand
    let isSelected: Bool

    var body: some View {
        HStack(spacing: Spacing.medium) {
            Image(systemName: command.systemImage)
                .frame(width: 22)
                .foregroundStyle(isSelected ? Palette.accent : Palette.secondaryText)
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(command.title)
                    .foregroundStyle(Palette.primaryText)
                if let subtitle = command.subtitle {
                    Text(subtitle)
                        .font(Typography.footnote)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            Spacer()
        }
        .padding(.horizontal, Spacing.small)
        .padding(.vertical, Spacing.small)
        .background(
            isSelected ? Palette.selection : Color.clear,
            in: .rect(cornerRadius: Radius.medium)
        )
        .contentShape(Rectangle())
    }
}
