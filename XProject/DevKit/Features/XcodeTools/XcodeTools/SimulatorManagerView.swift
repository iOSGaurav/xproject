import Observation
import SwiftUI

/// State for the Simulator Manager: the device list and in-flight operations.
@MainActor
@Observable
final class SimulatorStore {
    private(set) var groups: Loadable<[SimulatorRuntimeGroup]> = .idle
    private(set) var busyDeviceIDs: Set<String> = []
    var errorMessage: String?

    private let logger = DevKitLogger(category: .app)

    func load() async {
        groups = .loading
        do {
            groups = try await .loaded(SimulatorService.listRuntimeGroups())
        } catch {
            groups = .failed(wrap(error, code: "xcode.simulators.load"))
        }
    }

    func boot(_ device: SimulatorDevice) async {
        await perform(device) { try await SimulatorService.boot(device.udid) }
    }

    func shutdown(_ device: SimulatorDevice) async {
        await perform(device) { try await SimulatorService.shutdown(device.udid) }
    }

    func erase(_ device: SimulatorDevice) async {
        await perform(device) { try await SimulatorService.erase(device.udid) }
    }

    func isBusy(_ device: SimulatorDevice) -> Bool {
        busyDeviceIDs.contains(device.udid)
    }

    private func perform(_ device: SimulatorDevice, _ action: () async throws -> Void) async {
        busyDeviceIDs.insert(device.udid)
        defer { busyDeviceIDs.remove(device.udid) }
        do {
            try await action()
            await load()
        } catch {
            errorMessage = (error as? any DevKitError)?.message ?? "The simulator command failed."
            logger.error("simctl action failed for \(device.udid): \(String(describing: error))")
        }
    }

    private func wrap(_ error: any Error, code: String) -> any DevKitError {
        (error as? any DevKitError) ?? GenericError(code: code, wrapping: error)
    }
}

/// Lists simulators by runtime with boot / shut down / erase controls.
struct SimulatorManagerView: View {
    @State private var store = SimulatorStore()

    var body: some View {
        Group {
            switch store.groups {
            case .idle, .loading:
                ProgressView("Loading simulators…").frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .failed(error):
                EmptyStateView(
                    title: "Couldn’t List Simulators",
                    systemImage: "exclamationmark.triangle",
                    message: error.message + "\nEnsure Xcode command line tools are installed."
                )
            case let .loaded(groups):
                if groups.isEmpty {
                    EmptyStateView(title: "No Simulators", systemImage: "iphone.slash", message: "No available simulators were found.")
                } else {
                    list(groups)
                }
            }
        }
        .navigationTitle("Simulators")
        .toolbar {
            Button("Reload", systemImage: "arrow.clockwise") { Task { await store.load() } }
        }
        .task { if store.groups.value == nil { await store.load() } }
        .alert("Simulator Error", isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private func list(_ groups: [SimulatorRuntimeGroup]) -> some View {
        List {
            ForEach(groups) { group in
                Section(group.displayName) {
                    ForEach(group.devices) { device in
                        row(device)
                    }
                }
            }
        }
    }

    private func row(_ device: SimulatorDevice) -> some View {
        HStack(spacing: Spacing.medium) {
            Image(systemName: "iphone.gen3")
                .foregroundStyle(device.isBooted ? Palette.success : Palette.secondaryText)
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(device.name)
                Text(device.udid)
                    .font(Typography.codeSmall)
                    .foregroundStyle(Palette.tertiaryText)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer()
            if store.isBusy(device) {
                ProgressView().controlSize(.small)
            } else {
                Badge(
                    device.isBooted ? "Booted" : "Shutdown",
                    tint: device.isBooted ? Palette.success : Palette.neutral
                )
                controls(device)
            }
        }
        .padding(.vertical, Spacing.xxSmall)
    }

    @ViewBuilder
    private func controls(_ device: SimulatorDevice) -> some View {
        if device.isBooted {
            Button("Shut Down") { Task { await store.shutdown(device) } }
        } else {
            Button("Boot") { Task { await store.boot(device) } }
        }
        Menu {
            Button("Erase Content and Settings…", role: .destructive) {
                Task { await store.erase(device) }
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )
    }
}
