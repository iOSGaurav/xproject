import Foundation

/// The declarative description of a plugin, decoded from `manifest.json`.
///
/// The manifest is the single source of truth for a plugin's identity,
/// compatibility, requested permissions, and dependencies. The host validates
/// and inspects it *before* any plugin code is loaded, which is what allows
/// permission and compatibility decisions to be made safely up front.
public struct PluginManifest: Sendable, Codable, Hashable, Identifiable {
    /// The manifest schema version, for forward-compatible parsing.
    public let schemaVersion: Int
    public let id: String
    public let name: String
    public let version: SemanticVersion
    public let summary: String
    public let author: String
    public let iconSystemImage: String
    /// The minimum host (DevKit) version this plugin supports.
    public let minimumHostVersion: SemanticVersion
    public let entryPoint: EntryPoint
    public let permissions: [PermissionRequest]
    public let dependencies: [Dependency]

    public struct EntryPoint: Sendable, Codable, Hashable {
        public enum Kind: String, Sendable, Codable {
            /// A loadable code bundle identified by ``value`` (the bundle name).
            case bundle
            /// An in-process provider identified by ``value`` (the provider id).
            case builtin
        }

        public let kind: Kind
        public let value: String

        public init(kind: Kind, value: String) {
            self.kind = kind
            self.value = value
        }
    }

    public struct PermissionRequest: Sendable, Codable, Hashable {
        public let capability: PluginCapability
        /// A human-readable justification shown to the user at grant time.
        public let reason: String
        /// Optional scope narrowing the grant, e.g. a path prefix or host
        /// allowlist. Interpretation depends on the capability.
        public let scope: String?

        public init(capability: PluginCapability, reason: String, scope: String? = nil) {
            self.capability = capability
            self.reason = reason
            self.scope = scope
        }
    }

    public struct Dependency: Sendable, Codable, Hashable {
        public let id: String
        /// A version requirement string, e.g. `"^1.2.0"`.
        public let versionRequirement: String

        public init(id: String, versionRequirement: String) {
            self.id = id
            self.versionRequirement = versionRequirement
        }
    }

    public init(
        schemaVersion: Int = 1,
        id: String,
        name: String,
        version: SemanticVersion,
        summary: String,
        author: String,
        iconSystemImage: String = "puzzlepiece.extension",
        minimumHostVersion: SemanticVersion,
        entryPoint: EntryPoint,
        permissions: [PermissionRequest] = [],
        dependencies: [Dependency] = []
    ) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.name = name
        self.version = version
        self.summary = summary
        self.author = author
        self.iconSystemImage = iconSystemImage
        self.minimumHostVersion = minimumHostVersion
        self.entryPoint = entryPoint
        self.permissions = permissions
        self.dependencies = dependencies
    }

    /// The presentation metadata derived from this manifest.
    public func metadata() -> PluginMetadata {
        PluginMetadata(
            id: id,
            name: name,
            version: version,
            summary: summary,
            author: author,
            iconSystemImage: iconSystemImage
        )
    }

    /// Decodes and validates a manifest from raw JSON.
    public static func decode(from data: Data) throws -> PluginManifest {
        do {
            return try JSONDecoder().decode(PluginManifest.self, from: data)
        } catch {
            throw PluginError.invalidManifest(reason: String(describing: error))
        }
    }
}
