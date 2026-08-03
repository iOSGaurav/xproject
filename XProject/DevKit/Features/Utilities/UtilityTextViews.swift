import SwiftUI

/// Tests a regular expression against sample text and lists matches.
struct RegexToolView: View {
    @State private var pattern = ""
    @State private var sample = ""
    @State private var caseInsensitive = false

    var body: some View {
        UtilityLayout(title: "Regex Tester", subtitle: "Evaluate an ICU regular expression against text.") {
            TextField("Pattern", text: $pattern)
                .textFieldStyle(.roundedBorder)
                .font(Typography.code)

            Toggle("Case insensitive", isOn: $caseInsensitive)

            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text("Test string").font(Typography.headline)
                TextEditor(text: $sample)
                    .font(Typography.code)
                    .frame(minHeight: 120)
                    .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
            }

            results
        }
    }

    @ViewBuilder
    private var results: some View {
        switch evaluate() {
        case .empty:
            EmptyView()
        case let .invalid(message):
            Text("⚠︎ \(message)").foregroundStyle(Palette.danger)
        case let .matches(items):
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text("\(items.count) match\(items.count == 1 ? "" : "es")")
                    .font(Typography.headline)
                ForEach(Array(items.enumerated()), id: \.offset) { _, match in
                    ResultField(value: match)
                }
            }
        }
    }

    private enum Evaluation {
        case empty
        case invalid(String)
        case matches([String])
    }

    private func evaluate() -> Evaluation {
        guard !pattern.isEmpty, !sample.isEmpty else { return .empty }
        var options: NSRegularExpression.Options = []
        if caseInsensitive { options.insert(.caseInsensitive) }
        do {
            let regex = try NSRegularExpression(pattern: pattern, options: options)
            let range = NSRange(sample.startIndex..., in: sample)
            let matches = regex.matches(in: sample, range: range).compactMap { result -> String? in
                guard let range = Range(result.range, in: sample) else { return nil }
                return String(sample[range])
            }
            return .matches(matches)
        } catch {
            return .invalid(error.localizedDescription)
        }
    }
}

/// Renders Markdown into a formatted preview.
struct MarkdownToolView: View {
    @State private var source = "# Hello, DevKit\n\nType **Markdown** on the left and see it _rendered_ here.\n\n- Lists\n- `code`\n- [links](https://example.com)"

    private var rendered: AttributedString {
        (try? AttributedString(
            markdown: source,
            options: .init(interpretedSyntax: .full)
        )) ?? AttributedString(source)
    }

    var body: some View {
        UtilityLayout(title: "Markdown", subtitle: "Live Markdown preview.") {
            HStack(alignment: .top, spacing: Spacing.large) {
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    Text("Source").font(Typography.headline)
                    TextEditor(text: $source)
                        .font(Typography.code)
                        .frame(minHeight: 260)
                        .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
                }
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    Text("Preview").font(Typography.headline)
                    ScrollView {
                        Text(rendered)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                            .padding(Spacing.medium)
                    }
                    .frame(minHeight: 260)
                    .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.small))
                }
            }
        }
    }
}
