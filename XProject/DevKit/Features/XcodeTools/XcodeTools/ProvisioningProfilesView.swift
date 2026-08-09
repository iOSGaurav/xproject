import AppKit
import Observation
import SwiftUI

/// State for the provisioning profile inspector.
@MainActor
@Observable
final class ProvisioningStore {
    private(set) var profiles: Loadable<[ProvisioningProfile]> = .idle

    func load() async {
        profiles = .loading
        profiles = await .loaded(ProvisioningProfileService.profiles())
    }

    func reveal(_ profile: ProvisioningProfile) {
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: profile.filePath)])
    }
}

/// Lists installed provisioning profiles with their key details.
struct ProvisioningProfilesView: View {
    @State private var store = ProvisioningStore()

    var body: some View {
        Group {
            switch store.profiles {
            case .idle, .loading:
                ProgressView("Reading profiles…").frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed:
                EmptyStateView(title: "Unavailable", systemImage: "checkmark.seal", message: "Profiles could not be read.")
            case let .loaded(profiles):
                if profiles.isEmpty {
                    EmptyStateView(
                        title: "No Profiles",
                        systemImage: "checkmark.seal",
                        message: "No provisioning profiles are installed on this Mac."
                    )
                } else {
                    List(profiles) { profile in
                        row(profile)
                    }
                }
            }
        }
        .navigationTitle("Provisioning Profiles")
        .toolbar {
            Button("Reload", systemImage: "arrow.clockwise") { Task { await store.load() } }
        }
        .task { if store.profiles.value == nil { await store.load() } }
    }

    private func row(_ profile: ProvisioningProfile) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack {
                Text(profile.name).font(Typography.headline)
                if profile.isExpired {
                    Badge("Expired", systemImage: "xmark.circle", tint: Palette.danger)
                } else {
                    Badge("Valid", systemImage: "checkmark.circle", tint: Palette.success)
                }
                Spacer()
                Button("Reveal", systemImage: "folder") { store.reveal(profile) }
                    .buttonStyle(.borderless)
            }

            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], spacing: Spacing.xSmall) {
                detail("Team", profile.teamName)
                detail("Team ID", profile.teamIdentifier)
                detail("App ID", profile.appIDName)
                detail("Platforms", profile.platforms.joined(separator: ", "))
                detail("Devices", "\(profile.deviceCount)")
                detail("Entitlements", "\(profile.entitlementCount)")
                if let expiration = profile.expirationDate {
                    detail("Expires", expiration.formatted(date: .abbreviated, time: .omitted))
                }
                detail("UUID", profile.uuid)
            }
        }
        .padding(.vertical, Spacing.xSmall)
    }

    private func detail(_ label: String, _ value: String) -> some View {
        HStack(spacing: Spacing.xSmall) {
            Text(label)
                .font(Typography.caption)
                .foregroundStyle(Palette.tertiaryText)
            Text(value.isEmpty ? "—" : value)
                .font(Typography.footnote)
                .foregroundStyle(Palette.secondaryText)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }
}
