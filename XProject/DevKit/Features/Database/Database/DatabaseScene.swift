import SwiftUI

/// The SQLite Database feature: a tables sidebar beside a SQL editor and a
/// scrollable results grid.
public struct DatabaseScene: View {
    @State private var store = DatabaseStore()

    public init() {}

    public var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 320)
        } detail: {
            if store.filePath == nil {
                EmptyStateView(
                    title: "Open a Database",
                    systemImage: "cylinder.split.1x2",
                    message: "Open a SQLite file to browse its tables and run read-only queries.",
                    actionTitle: "Open Database…",
                    action: store.openFile
                )
            } else {
                editorAndResults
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
        List(selection: selectionBinding) {
            switch store.tables {
            case .idle:
                Section {
                    Text("No database open.").foregroundStyle(Palette.secondaryText)
                }
            case .loading:
                ProgressView()
            case let .failed(error):
                Section {
                    Label(error.message, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(Palette.danger)
                }
            case let .loaded(tables):
                Section("Tables") {
                    ForEach(tables) { table in
                        HStack {
                            Label(table.name, systemImage: "tablecells")
                            Spacer()
                            Text("\(table.rowCount)")
                                .font(Typography.caption)
                                .foregroundStyle(Palette.tertiaryText)
                        }
                        .tag(table.name)
                    }
                }
            }
        }
        .navigationTitle(store.fileName ?? "Database")
        .toolbar {
            Button("Open", systemImage: "folder", action: store.openFile)
        }
    }

    // MARK: Detail

    private var editorAndResults: some View {
        VSplitView {
            editor.frame(minHeight: 140)
            resultArea.frame(minHeight: 200)
        }
        .navigationTitle(store.fileName ?? "Database")
    }

    private var editor: some View {
        VStack(spacing: 0) {
            HStack {
                Text("SQL").font(Typography.caption).foregroundStyle(Palette.secondaryText)
                Spacer()
                if store.result.value != nil { exportMenu }
                Button {
                    Task { await store.runQuery() }
                } label: {
                    Label("Run", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!store.canRun)
                .keyboardShortcut(.return, modifiers: .command)
            }
            .padding(Spacing.small)
            Divider()
            TextEditor(text: $store.queryText)
                .font(Typography.code)
                .padding(Spacing.xSmall)
        }
    }

    @ViewBuilder
    private var resultArea: some View {
        switch store.result {
        case .idle:
            EmptyStateView(title: "No Results", systemImage: "tablecells", message: "Select a table or run a query.")
        case .loading:
            ProgressView("Running…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error):
            EmptyStateView(title: "Query Error", systemImage: "exclamationmark.triangle", message: error.message)
        case let .loaded(result):
            if result.columns.isEmpty {
                EmptyStateView(title: "No Output", systemImage: "checkmark", message: "The statement completed with no rows.")
            } else {
                VStack(spacing: 0) {
                    QueryResultGrid(result: result)
                    Divider()
                    Text("\(result.rowCount) rows")
                        .font(Typography.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Spacing.small)
                }
            }
        }
    }

    private var exportMenu: some View {
        Menu {
            ForEach(ReportFormat.allCases) { format in
                Button {
                    store.exportResult(as: format)
                } label: {
                    Label(format.displayName, systemImage: format.systemImage)
                }
            }
        } label: {
            Label("Export", systemImage: "square.and.arrow.up")
        }
        .fixedSize()
    }

    private var selectionBinding: Binding<String?> {
        Binding(
            get: { store.selectedTable },
            set: { name in
                guard let name, let table = store.tables.value?.first(where: { $0.name == name }) else { return }
                store.selectTable(table)
            }
        )
    }

    private var exportErrorBinding: Binding<Bool> {
        Binding(get: { store.exportError != nil }, set: { if !$0 { store.exportError = nil } })
    }
}

/// A scrollable grid rendering a ``QueryResult`` with fixed-width columns.
private struct QueryResultGrid: View {
    let result: QueryResult
    private let columnWidth: CGFloat = 170

    var body: some View {
        ScrollView(.horizontal) {
            VStack(alignment: .leading, spacing: 0) {
                headerRow
                Divider()
                ScrollView(.vertical) {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(result.rows.enumerated()), id: \.offset) { index, row in
                            dataRow(row, isOdd: index.isMultiple(of: 2) == false)
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private var headerRow: some View {
        HStack(spacing: 0) {
            ForEach(Array(result.columns.enumerated()), id: \.offset) { _, column in
                cell(column, width: columnWidth)
                    .font(Typography.codeSmall.weight(.semibold))
                    .foregroundStyle(Palette.primaryText)
            }
        }
        .background(Palette.elevatedSurface)
    }

    private func dataRow(_ row: [String], isOdd: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(row.enumerated()), id: \.offset) { _, value in
                cell(value.isEmpty ? "NULL" : value, width: columnWidth)
                    .font(Typography.codeSmall)
                    .foregroundStyle(value.isEmpty ? Palette.tertiaryText : Palette.secondaryText)
            }
        }
        .background(isOdd ? Palette.contentBackground.opacity(0.4) : Color.clear)
    }

    private func cell(_ text: String, width: CGFloat) -> some View {
        Text(text)
            .lineLimit(1)
            .truncationMode(.tail)
            .textSelection(.enabled)
            .padding(.horizontal, Spacing.small)
            .padding(.vertical, Spacing.xSmall)
            .frame(width: width, alignment: .leading)
            .overlay(alignment: .trailing) {
                Rectangle().fill(Palette.separator).frame(width: 1)
            }
    }
}
