import Foundation
import Observation

/// The observable state and behavior of the global command palette.
///
/// Owned by the app composition root so a single ⌘K surface spans every feature.
/// It aggregates commands from registered providers, fuzzy-filters and groups
/// them against the live query, tracks keyboard selection over the flattened
/// result list, and dispatches the chosen command.
@MainActor
@Observable
public final class CommandPaletteStore {
    public private(set) var isPresented = false
    public var query = ""
    public private(set) var selectedIndex = 0

    private var providers: [any PaletteCommandProvider] = []
    private var allCommands: [PaletteCommand] = []
    private let logger = DevKitLogger(category: .ui)

    public init() {}

    /// Registers the command providers. Called once at composition time.
    public func configure(providers: [any PaletteCommandProvider]) {
        self.providers = providers
    }

    // MARK: Presentation

    public func present() {
        isPresented = true
        query = ""
        selectedIndex = 0
        Task { await refresh() }
    }

    public func dismiss() {
        isPresented = false
    }

    public func toggle() {
        if isPresented { dismiss() } else { present() }
    }

    /// Re-polls every provider for its current commands.
    public func refresh() async {
        var collected: [PaletteCommand] = []
        for provider in providers {
            await collected.append(contentsOf: provider.commands())
        }
        allCommands = collected
    }

    // MARK: Results

    /// The filtered, ranked commands grouped for display.
    public var groupedResults: [PaletteResultGroup] {
        let scored: [(command: PaletteCommand, score: Int)] = allCommands.compactMap { command in
            guard let score = command.score(for: query) else { return nil }
            return (command, score)
        }
        let byGroup = Dictionary(grouping: scored, by: { $0.command.group })

        return PaletteGroup.allCases.compactMap { group in
            guard let entries = byGroup[group], !entries.isEmpty else { return nil }
            let ordered = entries
                .sorted { lhs, rhs in
                    lhs.score != rhs.score
                        ? lhs.score > rhs.score
                        : lhs.command.title.localizedCaseInsensitiveCompare(rhs.command.title) == .orderedAscending
                }
                .map(\.command)
            return PaletteResultGroup(group: group, commands: ordered)
        }
    }

    /// The flattened result list that keyboard selection indexes into.
    public var orderedCommands: [PaletteCommand] {
        groupedResults.flatMap(\.commands)
    }

    public var isEmpty: Bool { orderedCommands.isEmpty }

    /// The currently-highlighted command, clamped to a valid entry.
    public var selectedCommand: PaletteCommand? {
        let commands = orderedCommands
        guard !commands.isEmpty else { return nil }
        return commands[min(max(selectedIndex, 0), commands.count - 1)]
    }

    // MARK: Keyboard

    /// Resets selection to the first result; call when the query changes.
    public func resetSelection() {
        selectedIndex = 0
    }

    /// Moves the selection by `delta`, wrapping around the result list.
    public func moveSelection(by delta: Int) {
        let count = orderedCommands.count
        guard count > 0 else { return }
        selectedIndex = ((selectedIndex + delta) % count + count) % count
    }

    public func select(_ command: PaletteCommand) {
        guard let index = orderedCommands.firstIndex(where: { $0.id == command.id }) else { return }
        selectedIndex = index
    }

    // MARK: Execution

    /// Dismisses the palette and runs the highlighted command.
    public func executeSelected() async {
        guard let command = selectedCommand else { return }
        await execute(command)
    }

    public func execute(_ command: PaletteCommand) async {
        dismiss()
        logger.info("Executing palette command \(command.id).")
        await command.handler()
    }
}
