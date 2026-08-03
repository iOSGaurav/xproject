# XProject

XProject is a native macOS SwiftUI developer toolkit. It brings workspace
planning, project tracking, Git repository management, JSON tools, and everyday
developer utilities into one modular desktop app.

The app currently uses an in-app `DevKit` architecture under `XProject/DevKit`,
with shared design, navigation, persistence, networking, logging, plugin, and
feature code compiled directly into the Xcode project.

## Current Features

- Workspaces: create and manage persisted workspaces with notes, tasks, and
  structured workspace details.
- Projects: track projects, favorite them, filter by recent/favorite/all, and
  reveal project locations in Finder.
- Git: add local repositories, inspect status/history/branches/stashes/tags,
  view file and commit diffs, stage/unstage/discard changes, compose commits,
  and run common branch, stash, tag, fetch, pull, push, cherry-pick, and revert
  operations through the local Git CLI.
- JSON Tools: view, edit, format, query with JSONPath, validate against a JSON
  Schema subset, diff documents, and convert between JSON and YAML/XML/CSV
  subsets.
- Utilities: generate UUIDs/passwords/QR codes, encode Base64, compute hashes,
  decode JWTs, convert timestamps/colors, test regexes, and preview Markdown.
- Plugin foundation: shared plugin API, manifest, SDK helpers, registry,
  loader, command center, storage, permissions, and runtime context types.

## Project Structure

- `XProject/XProjectApp.swift` - main `@main` SwiftUI app entry point.
- `XProject/ContentView.swift` - legacy starter view retained by the Xcode
  template; the app now launches `RootView`.
- `XProject/DevKit/App` - application composition, feature rail, root shell,
  app sections, and shared SwiftData schema assembly.
- `XProject/DevKit/Core` - common utilities, typed errors, dependency values,
  networking, persistence, concurrency helpers, logging, shared models, and
  testing support.
- `XProject/DevKit/DesignSystem` - palette, typography, spacing, glass
  surfaces, shared UI, three-panel layout, and navigation helpers.
- `XProject/DevKit/Features` - feature modules for Workspace, Projects, Git,
  JSON Tools, and Utilities.
- `XProject/DevKit/Plugin` - plugin API, SDK, manifest parsing, dependency
  resolution, command execution, permission brokering, and runtime registry.
- `XProject/Docs` - contributor-facing project documentation.
- `docs/superpowers/specs` - implementation design notes and feature specs.
- `.github` - issue templates, pull request template, and CI workflows.

## Architecture

The app is composed from a thin SwiftUI shell:

1. `XProjectApp` opens `RootView` in a hidden-title-bar macOS window.
2. `RootView` owns `AppModel`, renders `FeatureRailView`, and switches between
   top-level feature scenes.
3. `AppSchema` builds one shared SwiftData `ModelContainer` from the persisted
   feature model sets.
4. Each feature owns its own scene, store, models, views, and repository/service
   contracts.

Persistent features use SwiftData repositories. Stateless tool features, such as
JSON and Utilities, keep state inside observable stores owned by their scenes.
Shared UI and infrastructure live in `DevKit/Core` and `DevKit/DesignSystem` so
features stay focused.

## Requirements

- Xcode 15 or newer
- Swift 6 project settings
- macOS 14 or newer
- Local Git executable for Git feature operations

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
`XProject/Docs/Contributing/GETTING_STARTED.md`.

## Documentation

- `XProject/Docs/README.md` - documentation hub.
- `XProject/Docs/Architecture/OVERVIEW.md` - architecture and module map.
- `XProject/Docs/Contributing/GETTING_STARTED.md` - local setup guide.
- `CONTRIBUTING.md` - contribution workflow.
- `docs/superpowers/specs/2026-08-04-json-module-design.md` - JSON module
  design and implementation notes.

## Development Notes

- Keep new feature code under `XProject/DevKit/Features/<FeatureName>`.
- Add persisted feature model types to `AppSchema.models`.
- Add new top-level features to `AppSection` and `RootView.featureScene`.
- Prefer shared design tokens and components from `DevKit/DesignSystem`.
- Route Git behavior through `GitServiceProtocol` instead of invoking process
  code from views.
- Update docs whenever setup, architecture, or feature behavior changes.

## License

XProject is released under the MIT License. See `LICENSE`.
