import Foundation

/// Discovers and instantiates on-disk plugin bundles.
///
/// Discovery reads and validates each `manifest.json` *before* loading any
/// code, so incompatible or malformed plugins are rejected without executing
/// them. Instantiation runs on the main actor because it touches the
/// Objective-C runtime to reach the bundle's principal class.
public struct PluginLoader: Sendable {
    /// A plugin found on disk, with its parsed manifest.
    public struct Discovered: Sendable {
        public let manifest: PluginManifest
        public let bundleURL: URL

        public init(manifest: PluginManifest, bundleURL: URL) {
            self.manifest = manifest
            self.bundleURL = bundleURL
        }
    }

    private let hostVersion: SemanticVersion
    private let logger = DevKitLogger(category: .plugin)

    public init(hostVersion: SemanticVersion) {
        self.hostVersion = hostVersion
    }

    /// Scans directories for `.devkitplugin` bundles with valid manifests.
    public func discover(in directories: [URL]) -> [Discovered] {
        let fileManager = FileManager.default
        var results: [Discovered] = []

        for directory in directories {
            guard let entries = try? fileManager.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil
            ) else { continue }

            for entry in entries where entry.pathExtension == PluginEntryPoint.bundleExtension {
                let manifestURL = entry.appendingPathComponent(PluginEntryPoint.manifestFileName)
                guard let data = try? Data(contentsOf: manifestURL),
                      let manifest = try? PluginManifest.decode(from: data) else {
                    logger.warning("Skipping \(entry.lastPathComponent): missing or invalid manifest.")
                    continue
                }
                results.append(Discovered(manifest: manifest, bundleURL: entry))
            }
        }
        return results
    }

    /// Verifies the host satisfies the plugin's minimum version requirement.
    public func validateCompatibility(_ manifest: PluginManifest) throws {
        guard hostVersion >= manifest.minimumHostVersion else {
            throw PluginError.incompatibleHost(
                required: manifest.minimumHostVersion.description,
                current: hostVersion.description
            )
        }
    }

    /// Loads the bundle and instantiates its ``Plugin`` via the principal class.
    @MainActor
    public func instantiate(_ discovered: Discovered) throws -> any Plugin {
        try validateCompatibility(discovered.manifest)

        guard discovered.manifest.entryPoint.kind == .bundle else {
            throw PluginError.loadFailed(reason: "Entry point is not a loadable bundle.")
        }

        let bundleURL = discovered.bundleURL
            .appendingPathComponent(discovered.manifest.entryPoint.value)

        guard let bundle = Bundle(url: bundleURL) else {
            throw PluginError.loadFailed(reason: "No bundle found at \(bundleURL.path).")
        }
        guard bundle.load() else {
            throw PluginError.loadFailed(reason: "Bundle failed to load: \(bundleURL.lastPathComponent).")
        }
        guard let principalClass = bundle.principalClass as? NSObject.Type else {
            throw PluginError.loadFailed(reason: "Bundle declares no Objective-C principal class.")
        }

        let instance = principalClass.init()
        guard let principal = instance as? PluginBundlePrincipal else {
            throw PluginError.loadFailed(
                reason: "Principal class does not conform to PluginBundlePrincipal."
            )
        }
        guard let plugin = principal.makePlugin() as? any Plugin else {
            throw PluginError.loadFailed(reason: "Principal did not produce a Plugin instance.")
        }
        return plugin
    }
}
