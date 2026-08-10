import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Generates typed model code from JSON in a chosen language.
struct JSONModelView: View {
    @Bindable var store: JSONStore
    @Environment(\.toastCenter) private var toast

    private var parseResult: JSONStore.ParseResult {
        JSONStore.parse(store.modelSubjectText)
    }

    private var generatedCode: String {
        guard case let .success(value) = parseResult else { return "" }
        return ModelCodeGenerator(language: store.modelLanguage, rootName: store.modelRootName)
            .generate(from: value)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            controls
            Divider()
            HSplitView {
                inputColumn
                outputColumn
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(JSONTool.model.title).font(Typography.largeTitle)
            Text(JSONTool.model.subtitle).font(Typography.subheadline).foregroundStyle(.secondary)
        }
        .padding([.horizontal, .top], Spacing.xLarge)
        .padding(.bottom, Spacing.medium)
    }

    private var controls: some View {
        HStack(spacing: Spacing.medium) {
            TextField("Root type name", text: $store.modelRootName)
                .frame(width: 200)
                .textFieldStyle(.roundedBorder)
            Picker("Language", selection: $store.modelLanguage) {
                ForEach(ModelLanguage.allCases) { Text($0.title).tag($0) }
            }
            .fixedSize()
            Spacer()
            ParseStatusLabel(result: parseResult)
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.bottom, Spacing.small)
    }

    private var inputColumn: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text("JSON").font(Typography.headline)
            CodeEditor(text: $store.modelSubjectText, highlightsJSON: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
        }
        .padding(Spacing.large)
        .frame(minWidth: 300)
    }

    private var outputColumn: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack {
                Text("\(store.modelLanguage.title) Model").font(Typography.headline)
                Spacer()
                Button("Copy", systemImage: "doc.on.doc") {
                    Clipboard.copy(generatedCode)
                    toast.show("Copied \(store.modelLanguage.title) model")
                }
                .buttonStyle(.borderless)
                Button("Save…", systemImage: "square.and.arrow.down", action: save)
                    .buttonStyle(.borderless)
                    .disabled(generatedCode.isEmpty)
            }
            CodeEditor(text: .constant(generatedCode), isEditable: false, highlightsJSON: false)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
        }
        .padding(Spacing.large)
        .frame(minWidth: 300)
    }

    private func save() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(sanitized(store.modelRootName)).\(store.modelLanguage.fileExtension)"
        if let type = UTType(filenameExtension: store.modelLanguage.fileExtension) {
            panel.allowedContentTypes = [type]
        }
        panel.prompt = "Save"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try generatedCode.write(to: url, atomically: true, encoding: .utf8)
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } catch {
            toast.show("Couldn’t save the file", systemImage: "xmark.circle.fill", tint: .danger)
        }
    }

    private func sanitized(_ name: String) -> String {
        let cleaned = name.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ", with: "")
        return cleaned.isEmpty ? "Model" : cleaned
    }
}

#Preview {
    JSONModelView(store: JSONStore())
        .frame(width: 1000, height: 700)
}
