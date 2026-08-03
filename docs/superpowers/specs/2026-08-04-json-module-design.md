# Step 11 — JSON Module Design

**Date:** 2026-08-04
**Feature folder:** `XProject/DevKit/Features/JSONTools/`
**Status:** Implemented

## Goal

Add a JSON feature module to the DevKit shell offering seven tools: Viewer,
Editor, Formatter, JSONPath, Schema Validation, Diff, and Convert
(JSON ⇄ YAML / XML / CSV). It follows the established three-panel module
convention (sidebar · content · inspector) used by Projects, Git, and Workspace.

Implementation now lives in `XProject/DevKit/Features/JSONTools/` and is wired
into `AppSection` and `RootView`.

## Constraints (decided)

- **Foundation-only.** No SPM packages. YAML/XML/CSV support is a pragmatic
  subset, not a spec-complete implementation.
- **No unit-test target.** Matches all 10 prior modules. Verification is via
  SwiftUI `#Preview`s plus a clean build. (The engines are pure and could be
  unit-tested later if a target is ever introduced.)
- **Both-direction conversion** for YAML/XML/CSV, within the subset limits below.
- **File-system-synchronized project.** New `.swift` files in the feature folder
  are auto-included by Xcode; no `project.pbxproj` per-file edits.

## Architecture

Three-panel scene (`ThreePanelScene` + `Router`), like `ProjectsScene`. The JSON
tools are stateless (no SwiftData), so `JSONScene` owns an `@Observable
JSONStore` and a `Router` — no `ModelContainer`.

- **Sidebar** — grouped tool list, selection-driven (like `UtilitiesScene`).
- **Content** — the selected tool's view.
- **Inspector** — contextual, live per-tool info: Viewer document stats +
  selected-node path; parse/validation errors elsewhere; short reference/help
  and converter limits.

**State model:** independent per tool. `JSONStore` holds *separate* fields per
tool (no shared document): `viewerText`, `editorText`, `formatterText`,
`pathText` + `pathQuery`, `schemaSubjectText` + `schemaText`, `convertText` +
format/direction, `diffLeftText` + `diffRightText`. The store is passed to both
content and inspector so the inspector reflects live state while inputs stay
independent between tools. Diff is the natural two-input tool.

### Shell wiring (two edits)

- `AppSection`: add `case json` (title "JSON", systemImage `curlybraces`).
- `RootView.featureScene`: add `case .json: JSONScene()`.

## Backbone: order-preserving JSON model

`JSONSerialization` loses object key order and gives weak error locations — both
unacceptable for a Viewer/Editor. A small hand-written core replaces it:

- **`JSONValue`** — enum: `.object([(String, JSONValue)])` (ordered),
  `.array([JSONValue])`, `.string`, `.number`, `.bool`, `.null`. Includes
  path-based access helpers used by the tree, JSONPath, and diff.
- **`JSONParser`** — order-preserving recursive-descent parser. Returns
  `JSONValue` or `JSONParseError(line:, column:, message:)`.
- **`JSONWriter`** — `JSONValue` → string: pretty / minified, configurable indent
  width, optional key sort.

Every tool consumes this model. Pure Foundation.

## Engines (pure, Foundation-only)

1. **`JSONValue`** — model + access helpers (see above).
2. **`JSONParser`** — order-preserving parse with positioned errors.
3. **`JSONWriter`** — pretty / minify / sort / indent.
4. **`JSONPathEngine`** — subset evaluator: `$`, `.key`, `['key']`, `[index]`,
   `[*]` wildcard, `..` recursive descent. Returns matches with their paths.
5. **`JSONSchemaValidator`** — JSON Schema subset: `type`, `required`,
   `properties`, `items`, `enum`, `minimum`/`maximum`, `minLength`/`maxLength`,
   `pattern`. Returns `[ValidationIssue(path:, message:)]`.
6. **`JSONDiffEngine`** — recursive structural diff → `[DiffEntry(path:, kind:)]`
   where kind is `added` / `removed` / `changed(old, new)`.
7. **`JSONConverters`** — YAML / XML / CSV ⇄ JSON (subset, see below).

### Conversion subset (documented in-app)

- **YAML** — emit block-style maps/lists/scalars; parse a common subset
  (indented maps/lists, scalars, quoted strings). Not anchors, tags, or the full
  flow grammar.
- **XML** — JSON→element tree; XML→JSON via Foundation `XMLParser`, attributes
  folded to `@name` keys, text to `#text`.
- **CSV** — array-of-flat-objects ⇄ rows, RFC-4180 quoting. Non-tabular JSON
  yields a clear "not tabular" message rather than a guess.

Each converter surfaces its limits in the inspector.

## View files

- **Shell/state:** `JSONTool` (enum + categories + icons), `JSONStore`,
  `JSONScene`, `JSONSidebarView`, `JSONInspectorView`.
- **Shared components:** `JSONTreeView` (recursive collapsible tree),
  `JSONEditorField` (monospaced editor with validation gutter / error line).
  Reuses `Clipboard` and `CopyButton` from the same target.
- **Per-tool views:** `JSONViewerView`, `JSONEditorView`, `JSONFormatterView`,
  `JSONPathView`, `JSONSchemaView`, `JSONDiffView`, `JSONConvertView`.

~18 focused files total, consistent with the module conventions.

## Error handling

- Parse failures render inline in the content area and in the inspector, with
  line/column from `JSONParseError`. No crashes on malformed input.
- JSONPath / schema / convert failures produce descriptive messages, never
  silent empty output.
- CSV/XML/YAML inputs outside the supported subset report the specific
  limitation.

## Testing / verification

No XCTest target (convention). Each tool view ships a `#Preview` with
representative sample JSON. Verification = building the app target clean and
exercising previews. Engines are written to be pure so a test target could be
added later without refactoring.

## Design tokens

Reuse `Spacing`, `Radius`, `Typography`, `Palette`, `EmptyStateView`. No
hard-coded colors or spacing.
