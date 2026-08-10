import SwiftUI

/// The trailing inspector: contextual, live information for the active tool.
struct JSONInspectorView: View {
    @Bindable var store: JSONStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                Text(store.activeTool.title)
                    .font(Typography.headline)

                switch store.activeTool {
                case .viewer: viewer
                case .editor: status(store.editorText)
                case .formatter: status(store.formatterText)
                case .path: path
                case .schema: schema
                case .diff: diff
                case .convert: convert
                case .model: status(store.modelSubjectText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.large)
        }
    }

    // MARK: Viewer

    @ViewBuilder
    private var viewer: some View {
        switch JSONStore.parse(store.viewerText) {
        case .empty:
            hint("Paste JSON to inspect its structure.")
        case let .failure(error):
            ParseStatusLabel(result: .failure(error))
        case let .success(value):
            let stats = value.makeStats()
            VStack(alignment: .leading, spacing: Spacing.small) {
                statRow("Nodes", "\(stats.nodeCount)")
                statRow("Max depth", "\(stats.maxDepth)")
                Divider()
                statRow("Objects", "\(stats.objectCount)")
                statRow("Arrays", "\(stats.arrayCount)")
                statRow("Strings", "\(stats.stringCount)")
                statRow("Numbers", "\(stats.numberCount)")
                statRow("Booleans", "\(stats.boolCount)")
                statRow("Nulls", "\(stats.nullCount)")
            }
            if let selectedPath = store.viewerSelectedPath {
                Divider()
                selectedNode(selectedPath, in: value)
            }
        }
    }

    @ViewBuilder
    private func selectedNode(_ path: String, in root: JSONValue) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text("Selected").font(Typography.caption).foregroundStyle(.secondary)
            Text(path).font(Typography.codeSmall).textSelection(.enabled)
            if let match = try? JSONPathEngine.evaluate(path, on: root).first {
                Text(match.value.typeName).font(Typography.footnote).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: JSONPath

    @ViewBuilder
    private var path: some View {
        switch JSONStore.parse(store.pathSubjectText) {
        case .empty:
            hint("Provide JSON, then query it with a JSONPath expression.")
        case let .failure(error):
            ParseStatusLabel(result: .failure(error))
        case let .success(value):
            if let matches = try? JSONPathEngine.evaluate(store.pathQuery, on: value) {
                statRow("Matches", "\(matches.count)")
            } else {
                hint("Enter a valid JSONPath query.")
            }
            Divider()
            syntaxHelp
        }
    }

    private var syntaxHelp: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text("Syntax").font(Typography.caption).foregroundStyle(.secondary)
            ForEach(Self.pathExamples, id: \.0) { example, description in
                HStack(alignment: .top, spacing: Spacing.small) {
                    Text(example).font(Typography.codeSmall).foregroundStyle(Palette.accent)
                    Text(description).font(Typography.footnote).foregroundStyle(.secondary)
                }
            }
        }
    }

    private static let pathExamples: [(String, String)] = [
        ("$.a.b", "child access"),
        ("$['a']", "quoted key"),
        ("$.a[0]", "array index"),
        ("$.a[*]", "all children"),
        ("$..name", "recursive key"),
    ]

    // MARK: Schema

    @ViewBuilder
    private var schema: some View {
        let subject = JSONStore.parse(store.schemaSubjectText)
        let schemaResult = JSONStore.parse(store.schemaText)
        switch (subject, schemaResult) {
        case let (.failure(error), _):
            labeled("Subject") { ParseStatusLabel(result: .failure(error)) }
        case let (_, .failure(error)):
            labeled("Schema") { ParseStatusLabel(result: .failure(error)) }
        case let (.success(value), .success(schema)):
            let issues = JSONSchemaValidator.validate(value, against: schema)
            if issues.isEmpty {
                Label("Passes validation", systemImage: "checkmark.seal.fill")
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.success)
            } else {
                statRow("Issues", "\(issues.count)")
            }
        default:
            hint("Provide both a document and a schema.")
        }
    }

    // MARK: Diff

    @ViewBuilder
    private var diff: some View {
        let left = JSONStore.parse(store.diffLeftText)
        let right = JSONStore.parse(store.diffRightText)
        switch (left, right) {
        case let (.failure(error), _):
            labeled("Left") { ParseStatusLabel(result: .failure(error)) }
        case let (_, .failure(error)):
            labeled("Right") { ParseStatusLabel(result: .failure(error)) }
        case let (.success(l), .success(r)):
            let entries = JSONDiffEngine.diff(l, r)
            statRow("Added", "\(entries.filter { if case .added = $0.kind { true } else { false } }.count)")
            statRow("Removed", "\(entries.filter { if case .removed = $0.kind { true } else { false } }.count)")
            statRow("Changed", "\(entries.filter { if case .changed = $0.kind { true } else { false } }.count)")
        default:
            hint("Provide JSON on both sides to compare.")
        }
    }

    // MARK: Convert

    private var convert: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            statRow("Format", store.convertFormat.title)
            statRow("Direction", store.convertDirection == .fromJSON ? "JSON → \(store.convertFormat.title)" : "\(store.convertFormat.title) → JSON")
            Divider()
            Text("Limitations").font(Typography.caption).foregroundStyle(.secondary)
            Text(store.convertFormat.limitations)
                .font(Typography.footnote)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Shared

    @ViewBuilder
    private func status(_ text: String) -> some View {
        let result = JSONStore.parse(text)
        if case .empty = result {
            hint("Paste JSON to validate it.")
        } else {
            ParseStatusLabel(result: result)
        }
    }

    private func statRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(Typography.footnote).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(Typography.codeSmall)
        }
    }

    private func labeled(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(title).font(Typography.caption).foregroundStyle(.secondary)
            content()
        }
    }

    private func hint(_ message: String) -> some View {
        Text(message)
            .font(Typography.footnote)
            .foregroundStyle(.secondary)
    }
}
