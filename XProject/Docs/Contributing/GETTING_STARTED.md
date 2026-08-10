# Getting Started

This guide helps you get XProject running locally and ready for development.

## Prerequisites

- macOS 15 or newer
- Xcode 16 or newer (Swift 6, strict concurrency)
- Git installed and available on your `PATH`
- Xcode command-line tools, for the simulator, DerivedData, and Push tools

## Clone and Open the Project

```sh
git clone https://github.com/iOSGaurav/xproject.git
cd xproject
open XProject.xcodeproj
```

In Xcode, select the `XProject` scheme and run the app.

## Build and Run

- Build the app target first to confirm the workspace is healthy.
- Run the app and verify the feature rail shows the full set of sections
  (Workspaces, Projects, Git, JSON, API, Mock, Network, Database, Firebase,
  Utilities, Xcode, Push, SwiftUI, Assets, Accessibility, Search, Reports,
  Analyzer, Settings) plus the ⌘K command palette and the feature-rail bell.
- The Git feature operates on local repositories through the Git executable, so
  add a valid repository path when testing that section.
- Some tools shell out (Xcode, Network, Database, Push); confirm Xcode
  command-line tools are installed if those sections report a tool error.
- SwiftData-backed sections create local app data at runtime. Use normal app
  data reset workflows if you need a clean persistence state while testing.

## Recommended First Steps

- Read the project overview in [XProject/Docs/README.md](../README.md).
- Read the architecture notes in
  [XProject/Docs/Architecture/OVERVIEW.md](../Architecture/OVERVIEW.md).
- Review the root [README](../../../README.md) for the current feature map.
- Familiarize yourself with the contribution workflow in
  [CONTRIBUTING.md](../../../CONTRIBUTING.md).

## Development Tips

- Keep feature changes inside `XProject/DevKit/Features/<FeatureName>` whenever
  possible.
- Put shared UI in `XProject/DevKit/DesignSystem` only when multiple features
  need it.
- Put cross-cutting infrastructure in `XProject/DevKit/Core`.
- Add persistent model types to `AppSchema.models`.
- Add new top-level feature scenes through both `AppSection` and
  `RootView.featureScene`.
- Update docs when setup, architecture, or user-visible behavior changes.
