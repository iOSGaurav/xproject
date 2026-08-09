import Foundation

/// Reads and parses installed `.mobileprovision` profiles.
///
/// A profile is a CMS-signed blob wrapping an XML property list. Rather than
/// decode the signature, we extract the embedded `<?xml … </plist>` range and
/// parse that — the same pragmatic approach Xcode-adjacent tools use.
public enum ProvisioningProfileService {
    /// Candidate directories where Xcode stores profiles (the location moved in
    /// newer Xcode versions, so both are scanned).
    private static var directories: [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            home.appendingPathComponent("Library/MobileDevice/Provisioning Profiles", isDirectory: true),
            home.appendingPathComponent("Library/Developer/Xcode/UserData/Provisioning Profiles", isDirectory: true),
        ]
    }

    public static func profiles() async -> [ProvisioningProfile] {
        let directories = directories
        return await Task.detached(priority: .userInitiated) {
            let fileManager = FileManager.default
            var results: [ProvisioningProfile] = []

            for directory in directories {
                guard let files = try? fileManager.contentsOfDirectory(
                    at: directory,
                    includingPropertiesForKeys: nil,
                    options: [.skipsHiddenFiles]
                ) else { continue }

                for file in files where file.pathExtension == "mobileprovision" || file.pathExtension == "provisionprofile" {
                    if let profile = parse(fileURL: file) {
                        results.append(profile)
                    }
                }
            }

            return results.sorted { lhs, rhs in
                lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        }.value
    }

    private static func parse(fileURL: URL) -> ProvisioningProfile? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8)) else { return nil }

        let plistData = data[start.lowerBound ..< end.upperBound]
        guard let plist = try? PropertyListSerialization.propertyList(
            from: plistData, options: [], format: nil
        ) as? [String: Any] else { return nil }

        let entitlements = plist["Entitlements"] as? [String: Any]
        let devices = plist["ProvisionedDevices"] as? [String]

        return ProvisioningProfile(
            uuid: plist["UUID"] as? String ?? fileURL.deletingPathExtension().lastPathComponent,
            name: plist["Name"] as? String ?? "Untitled Profile",
            teamName: plist["TeamName"] as? String ?? "—",
            teamIdentifier: (plist["TeamIdentifier"] as? [String])?.first ?? "—",
            appIDName: plist["AppIDName"] as? String ?? "—",
            platforms: plist["Platform"] as? [String] ?? [],
            creationDate: plist["CreationDate"] as? Date,
            expirationDate: plist["ExpirationDate"] as? Date,
            deviceCount: devices?.count ?? 0,
            entitlementCount: entitlements?.count ?? 0,
            filePath: fileURL.path
        )
    }
}
