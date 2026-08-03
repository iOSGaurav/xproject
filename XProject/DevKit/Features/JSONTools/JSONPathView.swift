import SwiftUI

/// The JSONPath tool: evaluate a path expression against a JSON document and
/// list the matching values.
struct JSONPathView: View {
    @Bindable var store: JSONStore

    var body: some View {
        JSONToolLayout(tool: .path) {
            HStack(spacing: Spacing.small) {
                Text("$").font(Typography.code).foregroundStyle(.secondary)
                TextField("JSONPath, e.g. $..name", text: $store.pathQuery)
                    .textFieldStyle(.roundedBorder)
                    .font(Typography.code)
            }
            HStack(alignment: .top, spacing: Spacing.large) {
                JSONEditorField(title: "JSON", text: $store.pathSubjectText, minHeight: 400)
                    .frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    Text("Results").font(Typography.headline)
                    results
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private var results: some View {
        switch JSONStore.parse(store.pathSubjectText) {
        case .empty:
            hint("Provide JSON to query.")
        case let .failure(error):
            ParseStatusLabel(result: .failure(error))
        case let .success(value):
            evaluated(value)
        }
    }

    private enum PathOutcome {
        case invalid(String)
        case empty
        case matches([JSONPathMatch])
    }

    private func outcome(for value: JSONValue) -> PathOutcome {
        do {
            let matches = try JSONPathEngine.evaluate(store.pathQuery, on: value)
            return matches.isEmpty ? .empty : .matches(matches)
        } catch let error as JSONPathEngine.EvaluationError {
            return .invalid(error.message)
        } catch {
            return .invalid(error.localizedDescription)
        }
    }

    @ViewBuilder
    private func evaluated(_ value: JSONValue) -> some View {
        switch outcome(for: value) {
        case let .invalid(message):
            Text("⚠︎ \(message)").font(Typography.footnote).foregroundStyle(Palette.danger)
        case .empty:
            hint("No matches.")
        case let .matches(matches):
            VStack(alignment: .leading, spacing: Spacing.small) {
                ForEach(Array(matches.enumerated()), id: \.offset) { _, match in
                    VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                        Text(match.path)
                            .font(Typography.codeSmall)
                            .foregroundStyle(Palette.accent)
                        Text(JSONWriter.string(from: match.value, options: .minified))
                            .font(Typography.code)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(Spacing.small)
                    .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
                }
            }
        }
    }

    private func hint(_ message: String) -> some View {
        Text(message).font(Typography.footnote).foregroundStyle(.secondary)
    }
}

#Preview {
    JSONPathView(store: JSONStore())
        .frame(width: 900, height: 600)
}
