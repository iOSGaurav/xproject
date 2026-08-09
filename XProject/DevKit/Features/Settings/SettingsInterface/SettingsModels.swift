import Foundation

// MARK: - Aggregate

/// The complete, persisted user configuration for the application.
///
/// A single pure value type composed of focused sub-settings. It is
/// storage-agnostic and free of any UI or DesignSystem dependency, so the
/// persistence layer, the store, and tests all share one decoupled contract.
/// Secrets (such as AI API keys) are deliberately **absent** here — they live in
/// a `SecureStore`, and only a non-secret ``AIProviderConfiguration/hasAPIKey``
/// flag is mirrored into this value.
public struct AppSettings: Sendable, Hashable, Codable {
    public var appearance: AppearanceSettings
    public var ai: AISettings
    public var shortcutOverrides: [KeyboardShortcut]
    public var developer: DeveloperSettings
    public var updates: UpdateSettings

    public init(
        appearance: AppearanceSettings = .init(),
        ai: AISettings = .init(),
        shortcutOverrides: [KeyboardShortcut] = [],
        developer: DeveloperSettings = .init(),
        updates: UpdateSettings = .init()
    ) {
        self.appearance = appearance
        self.ai = ai
        self.shortcutOverrides = shortcutOverrides
        self.developer = developer
        self.updates = updates
    }

    public static let `default` = AppSettings()
}

// MARK: - Appearance

/// The user's requested light/dark behavior.
///
/// Defined here rather than reusing the DesignSystem `Theme.Appearance` so the
/// settings interface stays free of any UI-layer dependency; the store maps this
/// onto the live theme.
public enum AppearancePreference: String, Sendable, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    public var systemImage: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }
}

/// Visual appearance preferences.
public struct AppearanceSettings: Sendable, Hashable, Codable {
    public var preference: AppearancePreference
    /// The accent color as a hex string, resolved to a color by the UI layer.
    public var accentColorHex: String
    /// Whether to render Liquid Glass surfaces where the OS supports them.
    public var prefersLiquidGlass: Bool

    public init(
        preference: AppearancePreference = .system,
        accentColorHex: String = "#0A84FF",
        prefersLiquidGlass: Bool = true
    ) {
        self.preference = preference
        self.accentColorHex = accentColorHex
        self.prefersLiquidGlass = prefersLiquidGlass
    }

    /// The curated accent swatches offered in the appearance pane.
    public static let accentSwatches: [String] = [
        "#0A84FF", "#5E5CE6", "#BF5AF2", "#FF375F",
        "#FF9F0A", "#FFD60A", "#30D158", "#64D2FF", "#8E8E93",
    ]
}

// MARK: - AI

/// A supported AI provider family.
public enum AIProviderKind: String, Sendable, Codable, CaseIterable, Identifiable {
    case openAI
    case anthropic
    case google
    case ollama
    case lmStudio

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .openAI: "OpenAI"
        case .anthropic: "Anthropic"
        case .google: "Google"
        case .ollama: "Ollama"
        case .lmStudio: "LM Studio"
        }
    }

    public var systemImage: String {
        switch self {
        case .openAI: "sparkle"
        case .anthropic: "a.circle"
        case .google: "g.circle"
        case .ollama: "cpu"
        case .lmStudio: "desktopcomputer"
        }
    }

    /// The default network endpoint for the provider.
    public var defaultBaseURL: String {
        switch self {
        case .openAI: "https://api.openai.com/v1"
        case .anthropic: "https://api.anthropic.com/v1"
        case .google: "https://generativelanguage.googleapis.com/v1beta"
        case .ollama: "http://localhost:11434"
        case .lmStudio: "http://localhost:1234/v1"
        }
    }

    /// A sensible default model identifier for the provider.
    public var defaultModel: String {
        switch self {
        case .openAI: "gpt-4o"
        case .anthropic: "claude-opus-4-8"
        case .google: "gemini-1.5-pro"
        case .ollama: "llama3.1"
        case .lmStudio: "local-model"
        }
    }

    /// Whether the provider authenticates with an API key. Local runtimes
    /// (Ollama, LM Studio) do not.
    public var requiresAPIKey: Bool {
        switch self {
        case .openAI, .anthropic, .google: true
        case .ollama, .lmStudio: false
        }
    }
}

/// A configured connection to an AI provider.
///
/// The API key itself is **not** stored on this value; it is held in a
/// `SecureStore` keyed by ``secureStoreKey``. ``hasAPIKey`` is a non-secret
/// mirror used only to drive the UI.
public struct AIProviderConfiguration: Identifiable, Sendable, Hashable, Codable {
    public let id: Identifier<AIProviderConfiguration>
    public var kind: AIProviderKind
    public var displayName: String
    public var baseURLString: String
    public var model: String
    public var isEnabled: Bool
    public var hasAPIKey: Bool

    public init(
        id: Identifier<AIProviderConfiguration> = .generate(),
        kind: AIProviderKind,
        displayName: String? = nil,
        baseURLString: String? = nil,
        model: String? = nil,
        isEnabled: Bool = true,
        hasAPIKey: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.displayName = displayName ?? kind.title
        self.baseURLString = baseURLString ?? kind.defaultBaseURL
        self.model = model ?? kind.defaultModel
        self.isEnabled = isEnabled
        self.hasAPIKey = hasAPIKey
    }

    /// The `SecureStore` account under which this provider's API key is kept.
    public var secureStoreKey: String { "ai.provider.\(id.rawValue)" }

    /// Whether the provider is usable: enabled and, if required, holding a key.
    public var isUsable: Bool {
        isEnabled && (!kind.requiresAPIKey || hasAPIKey)
    }
}

/// AI configuration: the set of providers and the preferred default.
public struct AISettings: Sendable, Hashable, Codable {
    public var providers: [AIProviderConfiguration]
    public var defaultProviderID: AIProviderConfiguration.ID?

    public init(
        providers: [AIProviderConfiguration] = [],
        defaultProviderID: AIProviderConfiguration.ID? = nil
    ) {
        self.providers = providers
        self.defaultProviderID = defaultProviderID
    }
}

// MARK: - Keyboard shortcuts

/// The modifier keys of a keyboard shortcut.
public struct ShortcutModifiers: OptionSet, Sendable, Hashable, Codable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let command = ShortcutModifiers(rawValue: 1 << 0)
    public static let shift = ShortcutModifiers(rawValue: 1 << 1)
    public static let option = ShortcutModifiers(rawValue: 1 << 2)
    public static let control = ShortcutModifiers(rawValue: 1 << 3)

    /// The modifier glyphs in canonical macOS order (⌃⌥⇧⌘).
    public var glyphs: String {
        var result = ""
        if contains(.control) { result += "⌃" }
        if contains(.option) { result += "⌥" }
        if contains(.shift) { result += "⇧" }
        if contains(.command) { result += "⌘" }
        return result
    }
}

/// A user-assignable keyboard shortcut, keyed by the stable identifier of the
/// command it triggers.
///
/// The catalog of commands and their defaults lives in the implementation; only
/// user overrides are persisted as values of this type.
public struct KeyboardShortcut: Sendable, Hashable, Codable, Identifiable {
    /// The stable identifier of the command this shortcut invokes.
    public var commandID: String
    /// The primary key, normalized to a lowercase character or a named key such
    /// as `"return"` or `"space"`.
    public var key: String
    public var modifiers: ShortcutModifiers

    public var id: String { commandID }

    public init(commandID: String, key: String, modifiers: ShortcutModifiers) {
        self.commandID = commandID
        self.key = key
        self.modifiers = modifiers
    }

    /// A human-readable representation such as `⌘K` or `⇧⌘return`.
    public var displayString: String {
        modifiers.glyphs + Self.displayKey(for: key)
    }

    private static func displayKey(for key: String) -> String {
        switch key.lowercased() {
        case "return", "\r": "⏎"
        case "space", " ": "␣"
        case "tab", "\t": "⇥"
        case "escape", "esc": "⎋"
        case "delete", "backspace": "⌫"
        case "up": "↑"
        case "down": "↓"
        case "left": "←"
        case "right": "→"
        default: key.uppercased()
        }
    }
}

// MARK: - Developer

/// Developer-mode preferences that unlock diagnostic and advanced behavior.
public struct DeveloperSettings: Sendable, Hashable, Codable {
    public var isDeveloperModeEnabled: Bool
    public var verboseLogging: Bool
    public var showsDebugOverlay: Bool
    /// Whether to permit loading plugins that are not code-signed. High-risk;
    /// off by default.
    public var allowsUnsignedPlugins: Bool

    public init(
        isDeveloperModeEnabled: Bool = false,
        verboseLogging: Bool = false,
        showsDebugOverlay: Bool = false,
        allowsUnsignedPlugins: Bool = false
    ) {
        self.isDeveloperModeEnabled = isDeveloperModeEnabled
        self.verboseLogging = verboseLogging
        self.showsDebugOverlay = showsDebugOverlay
        self.allowsUnsignedPlugins = allowsUnsignedPlugins
    }
}

// MARK: - Updates

/// The release channel the app tracks for updates.
public enum UpdateChannel: String, Sendable, Codable, CaseIterable, Identifiable {
    case stable
    case beta
    case nightly

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .stable: "Stable"
        case .beta: "Beta"
        case .nightly: "Nightly"
        }
    }

    public var detail: String {
        switch self {
        case .stable: "Well-tested releases on a slower cadence."
        case .beta: "Early access to upcoming features."
        case .nightly: "Bleeding-edge builds; may be unstable."
        }
    }
}

/// Software-update preferences.
public struct UpdateSettings: Sendable, Hashable, Codable {
    public var channel: UpdateChannel
    public var automaticallyChecks: Bool
    public var lastCheckedAt: Date?

    public init(
        channel: UpdateChannel = .stable,
        automaticallyChecks: Bool = true,
        lastCheckedAt: Date? = nil
    ) {
        self.channel = channel
        self.automaticallyChecks = automaticallyChecks
        self.lastCheckedAt = lastCheckedAt
    }
}
