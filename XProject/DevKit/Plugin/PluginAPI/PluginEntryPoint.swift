import Foundation

/// The Objective-C principal-class contract a code plugin bundle exposes.
///
/// A bundle plugin ships a principal class (declared via `NSPrincipalClass` in
/// its `Info.plist`) conforming to this protocol. The host loads the bundle,
/// instantiates the principal, and calls ``makePlugin()`` to obtain the Swift
/// ``Plugin`` instance. Using an `@objc` seam keeps the loadable boundary
/// stable and inspectable via the Objective-C runtime.
@objc public protocol PluginBundlePrincipal: NSObjectProtocol {
    /// Produces the plugin instance. The returned object must conform to
    /// ``Plugin``; the host validates this after the call.
    @objc func makePlugin() -> AnyObject
}

/// Well-known constants for the loadable plugin boundary.
public enum PluginEntryPoint {
    /// The `Info.plist` key whose value names the principal class.
    public static let principalClassInfoKey = "NSPrincipalClass"

    /// The file name of the manifest inside a `.devkitplugin` bundle.
    public static let manifestFileName = "manifest.json"

    /// The file extension of an installable plugin bundle.
    public static let bundleExtension = "devkitplugin"
}
