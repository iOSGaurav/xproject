# Documentation

Welcome to the XProject documentation hub. These guides describe the current
macOS SwiftUI DevKit app: its architecture, setup flow, feature modules, and
contribution expectations.

## Start Here

- [Architecture Overview](Architecture/OVERVIEW.md) - how the app shell,
  shared infrastructure, feature scenes, SwiftData persistence, and plugin
  runtime fit together.
- [Getting Started](Contributing/GETTING_STARTED.md) - prerequisites, clone
  steps, Xcode setup, and first-build guidance.
- [Contributing Guide](../../CONTRIBUTING.md) - workflow expectations, review
  habits, and pull request guidance.

## Feature Areas

- Workspaces - persisted workspace planning with notes, tasks, and detail
  editing.
- Projects - project records with favorites, recent activity, filtering, and
  Finder integration.
- Git - repository status, diffs, history, branches, stashes, tags, commit
  composition, and sync operations powered by the local Git CLI.
- JSON Tools - viewer, editor with one-click repair of malformed JSON,
  formatter, JSONPath, schema validation and generation, model code generation
  (Swift/Kotlin/TypeScript/Go/Python/Dart with enum inference), diff, and
  YAML/XML/CSV conversion subsets.
- Utilities - generators, encoders, converters, and text tools for common
  developer tasks.
- Settings - appearance and theming, rebindable keyboard shortcuts, AI provider
  management with Keychain-stored credentials, plugin enable/permission control,
  update preferences, and developer options.
- Command Palette - global ⌘K launcher with fuzzy search over navigation,
  projects, and plugin commands.
- Search - global search across projects, workspaces, plugins, and project files
  (reveals matches in Finder).
- Notifications - in-app inbox surfaced from the feature-rail bell, plus
  transient toast confirmations for actions like copy and save.
- Menu-bar item - shows the mock server status with start/stop and quick access
  from the macOS menu bar.
- Reports - build Projects/Plugins/Environment reports and export to Markdown,
  HTML, JSON, CSV, or PDF.
- Analyzer - scan a Swift source tree for force unwraps, empty catches, TODOs,
  long lines, and more, with severity filtering and export.
- Xcode - simulator manager, DerivedData cleaner, and provisioning-profile
  inspector.
- SwiftUI - SF Symbols browser, color/typography/spacing reference, and a
  light/dark/Dynamic Type/RTL preview canvas.
- Accessibility - WCAG contrast checker, design-system palette audit, and live
  accessibility-settings status.
- API - a REST client with environment variables, history, and a response
  viewer.
- Mock - a local HTTP mock server with path params, query/header match rules,
  inline or file-backed responses, `{{token}}` templating, response variants, a
  proxy/record mode, and a live request log.
- Push - send test push notifications to a booted simulator or a physical device
  (APNs HTTP/2 with an ES256-signed `.p8`), including rich notifications.
- Network - DNS lookup, ping, port scanning, and TLS certificate inspection.
- Database - open a SQLite file read-only, browse tables, run queries, and
  export results.
- Assets - browse images, view dimensions and sizes, and find duplicate files.
- Firebase - inspect a GoogleService-Info.plist or google-services.json.

## Documentation Goals

These docs help contributors understand the project structure quickly, build and
run the app locally, follow repository conventions, and keep future changes easy
to review.
