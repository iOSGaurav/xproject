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
- JSON Tools - viewer, editor, formatter, JSONPath, schema validation, diff, and
  YAML/XML/CSV conversion subsets.
- Utilities - generators, encoders, converters, and text tools for common
  developer tasks.

## Related Docs

- [JSON Module Design](../../docs/superpowers/specs/2026-08-04-json-module-design.md)
  - implementation notes for the JSON feature.

## Documentation Goals

These docs help contributors understand the project structure quickly, build and
run the app locally, follow repository conventions, and keep future changes easy
to review.
