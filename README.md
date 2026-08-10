# XProject

XProject is a native macOS SwiftUI developer toolkit — a single app that brings
project and workspace management together with a broad set of everyday developer
tools: Git, an API client, a mock server, JSON tooling, network and database
utilities, Xcode helpers, accessibility auditing, and more.

The app is built as an in-app `DevKit` architecture under `XProject/DevKit`, with
shared design, navigation, persistence, networking, security, logging, plugin,
and feature code compiled directly into the Xcode project. Every feature is its
own module; the app shell wires them together through a small set of
composition-root types.

## Features

Each of these is a top-level section in the feature rail (`AppSection`):

- **Workspaces** — persisted workspaces with notes, tasks, environment
  variables, scripts, and bookmarks.
- **Projects** — project records with favorites, recent activity, health status,
  tags, and Finder integration.
- **Git** — add local repositories and inspect status, history, branches,
  stashes, tags, and diffs; stage/commit; and run fetch/pull/push, cherry-pick,
  and revert through the local Git CLI.
- **JSON** — viewer, editor (with one-click **repair** of malformed JSON),
  formatter, JSONPath, schema validation and **schema generation**, diff,
  YAML/XML/CSV conversion, and **model code generation** (Swift, Kotlin,
  TypeScript, Go, Python, Dart) with enum inference.
- **API** — a REST client with `{{variable}}` environments, request history, and
  a response viewer with status, timing, and syntax-highlighted JSON.
- **Mock** — a local HTTP mock server: define endpoints with path params
  (`/users/:id`), query/header match rules, inline or file-backed responses,
  `{{token}}` templating, response variants, a proxy/record mode, and a live
  request log. Endpoint definitions persist to a config file.
- **Network** — DNS lookup, ping, concurrent port scanning, and TLS certificate
  inspection.
- **Database** — open a SQLite file read-only, browse tables, run queries, and
  export results.
- **Firebase** — inspect a `GoogleService-Info.plist` or `google-services.json`.
- **Utilities** — UUIDs, passwords, QR codes, Base64, hashes, JWT decode,
  timestamp/color converters, regex tester, and Markdown preview.
- **Xcode** — simulator manager (`simctl`), DerivedData cleaner, and
  provisioning-profile inspector.
- **Push** — send test push notifications to a booted simulator (`simctl push`)
  or a physical device (real APNs HTTP/2, ES256-signed from your `.p8`), with a
  rich-notification payload builder.
- **SwiftUI** — SF Symbols browser, color/typography/spacing reference, and a
  light/dark/Dynamic Type/RTL preview canvas.
- **Assets** — browse images with dimensions and sizes, and find duplicate files
  by content hash.
- **Accessibility** — WCAG contrast checker, design-system palette audit, and a
  live view of accessibility settings.
- **Search** — global search across projects, workspaces, plugins, and project
  files (reveals matches in Finder).
- **Reports** — build Projects/Plugins/Environment reports and export to
  Markdown, HTML, JSON, CSV, or PDF.
- **Analyzer** — scan a Swift source tree for force unwraps, empty catches,
  TODOs, long lines, and more, with severity filtering and export.
- **Settings** — appearance/theming, rebindable keyboard shortcuts, AI provider
  management with Keychain-stored credentials, plugin permissions, update
  preferences, and developer options.

Cross-cutting shell features, available from anywhere:

- **Command Palette** — a global ⌘K launcher with fuzzy search over navigation,
  projects, and plugin commands.
- **Notifications** — an in-app inbox surfaced from the feature-rail bell.
- **Toasts** — transient "Copied / Saved / Formatted" confirmations.
- **Menu-bar item** — shows the mock server status and offers start/stop and
  quick access from the macOS menu bar.
- **Plugin system** — a shared plugin API, manifest, SDK, registry, permission
  broker, and sandboxed runtime context.

## Project Structure

- `XProject/XProjectApp.swift` — the `@main` app entry point; owns `AppModel`,
  the main window, and the menu-bar extra.
- `XProject/DevKit/App` — composition root, feature rail, root shell, app
  sections, and shared SwiftData schema assembly.
- `XProject/DevKit/Core` — common types, typed errors, dependency values,
  networking, persistence, concurrency helpers, logging, security (Keychain),
  process execution, shared models (fuzzy matcher, semantic version), and test
  support.
- `XProject/DevKit/DesignSystem` — palette, typography, spacing, glass surfaces,
  shared UI (including the syntax-highlighting `CodeEditor` and `ToastCenter`),
  the three-panel scene, and navigation helpers.
- `XProject/DevKit/Features` — the feature modules listed above.
- `XProject/DevKit/Plugin` — plugin API, SDK, manifest parsing, dependency
  resolution, command execution, permission brokering, and runtime registry.
- `XProject/Docs` — contributor-facing project documentation.
- `.github` — issue templates, pull request template, and CI workflows.

## Architecture

The app is composed from a thin SwiftUI shell:

1. `XProjectApp` owns `AppModel` and opens `RootView` in a hidden-title-bar
   window, plus a `MenuBarExtra`.
2. `RootView` renders `FeatureRailView` and switches between top-level feature
   scenes; it also mounts the ⌘K palette overlay and the toast overlay.
3. `AppSchema` builds one shared SwiftData `ModelContainer` from the persisted
   feature model sets.
4. Each feature owns its own scene, store, models, views, and repository/service
   contracts. App-wide state (settings, command palette, notifications, mock
   server, toasts) is owned by `AppModel` so it survives navigation.

Persistent features use SwiftData repositories behind protocols; stateless tool
features keep state in observable stores. Shared UI and infrastructure live in
`DevKit/Core` and `DevKit/DesignSystem` so features stay focused. See
[XProject/Docs/Architecture/OVERVIEW.md](XProject/Docs/Architecture/OVERVIEW.md).

## Requirements

- macOS 15 or newer
- Xcode 16 or newer (Swift 6, strict concurrency)
- A local Git executable for the Git feature
- Xcode command-line tools for the simulator, DerivedData, and Push tools

## Getting Started

1. Clone the repository:

   ```sh
   git clone https://github.com/iOSGaurav/xproject.git
   cd xproject
   ```

2. Open `XProject.xcodeproj` in Xcode.
3. Select the `XProject` scheme.
4. Build and run the app.

For more setup detail, see
[XProject/Docs/Contributing/GETTING_STARTED.md](XProject/Docs/Contributing/GETTING_STARTED.md).

## Documentation

- [XProject/Docs/README.md](XProject/Docs/README.md) — documentation hub.
- [XProject/Docs/Architecture/OVERVIEW.md](XProject/Docs/Architecture/OVERVIEW.md) — architecture and module map.
- [XProject/Docs/Contributing/GETTING_STARTED.md](XProject/Docs/Contributing/GETTING_STARTED.md) — local setup guide.
- [CONTRIBUTING.md](CONTRIBUTING.md) — contribution workflow.

## Development Notes

- Keep new feature code under `XProject/DevKit/Features/<FeatureName>`.
- Add persisted feature model types to `AppSchema.models`.
- Add new top-level features to `AppSection` and `RootView.featureScene`.
- Prefer shared design tokens and components from `DevKit/DesignSystem`.
- Route external processes through `Core/DevKitProcess/ProcessService`, secrets
  through `SecureStore`, and Git behavior through `GitServiceProtocol`.
- Update docs whenever setup, architecture, or feature behavior changes.

## License

XProject is released under the MIT License. See [LICENSE](LICENSE).
