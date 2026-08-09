import SwiftUI

/// The Static Analyzer feature: a summary/filter sidebar beside grouped findings.
public struct StaticAnalyzerScene: View {
    @State private var store = StaticAnalyzerStore()

    public init() {}

    public var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 240, ideal: 260, max: 320)
        } detail: {
            detail
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Choose Folder…", systemImage: "folder", action: store.chooseFolder)
                if store.report.value != nil {
                    Button("Re-scan", systemImage: "arrow.clockwise") {
                        Task { await store.rescan() }
                    }
                    exportMenu
                }
            }
        }
        .alert("Export Failed", isPresented: exportErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.exportError ?? "")
        }
    }

    // MARK: Sidebar

    @ViewBuilder
    private var sidebar: some View {
        List {
            if let report = store.report.value {
                Section("Summary") {
                    LabeledContent("Files Scanned", value: "\(report.scannedFileCount)")
                    LabeledContent("Findings", value: "\(report.findings.count)")
                    LabeledContent("Duration", value: String(format: "%.2fs", report.duration))
                }

                Section("Severity") {
                    ForEach(AnalysisSeverity.allCases.reversed()) { severity in
                        Toggle(isOn: severityBinding(severity)) {
                            HStack {
                                Label(severity.title, systemImage: severity.systemImage)
                                    .foregroundStyle(tint(for: severity))
                                Spacer()
                                Text("\(report.count(for: severity))")
                                    .foregroundStyle(Palette.secondaryText)
                            }
                        }
                    }
                }

                Section("Rules") {
                    ForEach(AnalysisRuleCatalog.all) { rule in
                        let count = report.count(forRuleID: rule.id)
                        Label {
                            HStack {
                                Text(rule.name)
                                Spacer()
                                Text("\(count)").foregroundStyle(Palette.tertiaryText)
                            }
                        } icon: {
                            Image(systemName: rule.systemImage)
                                .foregroundStyle(tint(for: rule.severity))
                        }
                    }
                }
            } else {
                Section {
                    Text("Choose a folder to analyze its Swift source for common issues.")
                        .foregroundStyle(Palette.secondaryText)
                }
            }
        }
        .navigationTitle("Analyzer")
    }

    // MARK: Detail

    @ViewBuilder
    private var detail: some View {
        switch store.report {
        case .idle:
            EmptyStateView(
                title: "Analyze a Project",
                systemImage: "ladybug",
                message: "Pick a folder to scan its Swift files for force unwraps, empty catches, TODOs, and more.",
                actionTitle: "Choose Folder…",
                action: store.chooseFolder
            )
        case .loading:
            ProgressView("Analyzing…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error):
            EmptyStateView(title: "Analysis Failed", systemImage: "exclamationmark.triangle", message: error.message)
        case .loaded:
            if store.filteredByFile.isEmpty {
                EmptyStateView(
                    title: "No Findings",
                    systemImage: "checkmark.seal",
                    message: "Nothing matched the active severity filters. Clean code, or widen the filters."
                )
            } else {
                findingsList
            }
        }
    }

    private var findingsList: some View {
        List {
            ForEach(store.filteredByFile, id: \.relativePath) { group in
                Section {
                    ForEach(group.findings) { finding in
                        FindingRow(finding: finding, tint: tint(for: finding.severity)) {
                            store.open(finding)
                        }
                    }
                } header: {
                    HStack {
                        Label(group.relativePath, systemImage: "swift")
                            .lineLimit(1)
                            .truncationMode(.head)
                        Spacer()
                        Text("\(group.findings.count)").foregroundStyle(Palette.tertiaryText)
                    }
                }
            }
        }
    }

    private var exportMenu: some View {
        Menu {
            ForEach(ReportFormat.allCases) { format in
                Button {
                    store.export(as: format)
                } label: {
                    Label(format.displayName, systemImage: format.systemImage)
                }
            }
        } label: {
            Label("Export", systemImage: "square.and.arrow.up")
        }
    }

    // MARK: Helpers

    private func severityBinding(_ severity: AnalysisSeverity) -> Binding<Bool> {
        Binding(
            get: { store.isSeverityActive(severity) },
            set: { _ in store.toggleSeverity(severity) }
        )
    }

    private func tint(for severity: AnalysisSeverity) -> Color {
        switch severity {
        case .info: Palette.info
        case .warning: Palette.warning
        case .error: Palette.danger
        }
    }

    private var exportErrorBinding: Binding<Bool> {
        Binding(
            get: { store.exportError != nil },
            set: { if !$0 { store.exportError = nil } }
        )
    }
}

/// A single finding row: severity icon, message, location, and code snippet.
private struct FindingRow: View {
    let finding: AnalysisFinding
    let tint: Color
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(alignment: .top, spacing: Spacing.small) {
                Image(systemName: finding.severity.systemImage)
                    .foregroundStyle(tint)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    HStack(spacing: Spacing.xSmall) {
                        Text(finding.message)
                            .foregroundStyle(Palette.primaryText)
                        Badge(finding.ruleName, tint: tint)
                    }
                    Text(finding.snippet)
                        .font(Typography.codeSmall)
                        .foregroundStyle(Palette.secondaryText)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text("Line \(finding.line)")
                        .font(Typography.caption)
                        .foregroundStyle(Palette.tertiaryText)
                }
                Spacer()
                Image(systemName: "arrow.up.forward.square")
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.tertiaryText)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, Spacing.xxSmall)
    }
}
