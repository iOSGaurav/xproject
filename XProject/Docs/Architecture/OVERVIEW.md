# Architecture Overview

XProject is organized as a native macOS SwiftUI app with a modular `DevKit`
folder inside the app target. The architecture separates composition, feature
state, shared UI, persistence, infrastructure, and plugin runtime code.

## Composition

- `XProjectApp` is the app entry point. It owns `AppModel`, opens `RootView` in
  the main window, and adds a `MenuBarExtra` that shows the mock server status —
  both share the same `AppModel`.
- `RootView` renders the feature rail and switches between top-level feature
  scenes. It also mounts the ⌘K command-palette overlay and the toast overlay,
  and projects the live `Theme` into the environment.
- `AppSection` defines the visible app sections: Workspaces, Projects, Git,
  JSON, API, Mock, Network, Database, Firebase, Utilities, Xcode, Push, SwiftUI,
  Assets, Accessibility, Search, Reports, Analyzer, and Settings.
- Cross-cutting surfaces sit above every section, all owned by `AppModel` so they
  persist across navigation: the global ⌘K command palette (`CommandPaletteStore`,
  extensible `PaletteCommandProvider`s), the in-app notification inbox
  (`NotificationCenterStore`, shown via the feature-rail bell), the transient
  `ToastCenter`, and the `MockEndpointStore` (so a running mock server and its
  request log survive leaving the Mock section).
- `AppSchema` gathers persistent model types from feature modules and builds the
  shared SwiftData `ModelContainer`.

## Core Layers

- App: root shell, app model, feature rail, section selection, and shared schema
  setup.
- Features: self-contained feature scenes, stores, views, models, repositories,
  and service contracts.
- DesignSystem: shared styling tokens, navigation helpers, state views, badges,
  rows, the reusable three-panel scene, the syntax-highlighting `CodeEditor`
  (an `NSTextView` bridge with a line-number gutter), and the `ToastCenter`.
- Core: common types, dependency values, networking (`HTTPClient`), persistence
  protocols, concurrency utilities, logging, security (`SecureStore` /
  `KeychainSecureStore`), process execution (`ProcessService`), shared domain
  helpers (`FuzzyMatcher`, `SemanticVersion`), and test helpers.
- Plugin: public plugin API, SDK helpers, manifests, dependency resolution,
  runtime registry, command center, storage, permissions, and process execution.

## Feature Modules

Persistent feature modules expose models and repository implementations:

- Workspace: `WorkspacePersistence.models`,
  `WorkspaceRepositoryProtocol`, `SwiftDataWorkspaceRepository`, and
  `WorkspaceStore`.
- Projects: `ProjectsPersistence.models`, `ProjectsRepositoryProtocol`,
  `SwiftDataProjectsRepository`, and `ProjectsStore`.
- Git: `GitPersistence.models`, `GitServiceProtocol`,
  `GitRepositoryListStore`, `GitCLIService`, parsers, and `GitStore`.

Stateless tool modules keep their state in scene-owned stores:

- JSON Tools: `JSONStore`, parser/writer engines, JSONPath, schema validation
  and generation, one-click `JSONRepair`, `ModelCodeGenerator` (Swift, Kotlin,
  TypeScript, Go, Python, Dart), diffing, converters, and a three-panel scene.
- Utilities: `UtilityTool` categories and focused tool views in a split view.
- API Client, Network Tools, Database, Xcode Tools, Push, SwiftUI Tools, Assets,
  Accessibility, Search, Reporting, Static Analyzer, Firebase: each is a
  self-contained module following the same interface/implementation seam. Tools
  that shell out reuse `Core/DevKitProcess/ProcessService`; the mock server runs
  a `NWListener`-based HTTP server; exports flow through the Reporting pipeline.

Settings is a persisted feature with one deliberate difference: its store is
owned by the app composition root, not the scene, because preferences apply
window-wide. `SettingsPersistence.models`, `SettingsRepositoryProtocol`,
`SwiftDataSettingsRepository` (a singleton JSON-blob record), and `SettingsStore`
follow the standard seam; `SettingsStore` also derives the live `Theme` the shell
projects into the environment. Panes cover appearance, keyboard shortcuts (with
an AppKit `NSViewRepresentable` recorder), AI providers, plugins, updates, and
developer options. AI API keys never touch SwiftData — they live in a
`SecureStore` (Keychain-backed `KeychainSecureStore`, with an in-memory variant
for tests and previews), and only a non-secret presence flag is persisted.

## Data Flow

Views call intent methods on observable stores. Stores coordinate repositories
or services, update `Loadable` state, and surface typed errors. Views do not
reach directly into SwiftData, Git process execution, or plugin runtime details.

For persisted features:

1. `RootView` passes the shared `ModelContainer` into the feature scene.
2. The scene constructs a SwiftData repository.
3. The store loads and mutates data through the repository protocol.
4. UI observes store state and invokes store intents.

For Git:

1. Repositories are saved as persisted references.
2. `GitStore` asks `GitServiceProtocol` for status, history, diffs, branches,
   stashes, tags, and actions.
3. `GitCLIService` delegates command execution to `GitProcessRunner`.

## Adding a Top-Level Feature

1. Create the feature folder under `XProject/DevKit/Features`.
2. Add models, stores, repositories, services, and views inside that feature
   boundary.
3. If the feature persists data, expose a persistence model list and append it
   to `AppSchema.models`.
4. Add a case to `AppSection`.
5. Add the scene branch in `RootView.featureScene`.
6. Reuse `DesignSystem` tokens and shared state views before adding new UI
   primitives.

## Useful Entry Points

- `XProject/XProjectApp.swift`
- `XProject/DevKit/App/RootFeature/RootView.swift`
- `XProject/DevKit/App/AppFeature/AppModel.swift`
- `XProject/DevKit/App/AppFeature/AppSchema.swift`
- `XProject/DevKit/App/AppFeature/AppSection.swift`
- `XProject/DevKit/DesignSystem/SharedUI/ThreePanelScene.swift`
- `XProject/DevKit/Features`
