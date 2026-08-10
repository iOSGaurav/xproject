//
//  XProjectApp.swift
//  XProject
//
//  Created by Gaurav Parmar on 02/08/26.
//

import AppKit
import SwiftUI

@main
struct XProjectApp: App {
    /// The composition root, owned here so both the main window and the menu-bar
    /// extra share the same running mock server and app state.
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
        }
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unified)

        MenuBarExtra {
            MenuBarView(store: model.mockServerStore, onOpen: activateMainWindow)
        } label: {
            MenuBarLabel(isRunning: model.mockServerStore.isRunning)
        }
        .menuBarExtraStyle(.window)
    }

    /// Brings the app forward, shows the main window, and selects the Mock section.
    @MainActor
    private func activateMainWindow() {
        model.selectedSection = .mock
        NSApplication.shared.activate(ignoringOtherApps: true)
        NSApplication.shared.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
    }
}
