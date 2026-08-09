import AppKit
import SwiftUI

/// Audits the design-system text-on-surface color pairs against WCAG AA, in a
/// selected appearance, and can export a full WCAG report.
struct PaletteAuditView: View {
    @State private var mode: AuditMode = .light
    @State private var exportError: String?

    private var rows: [PaletteAuditor.Row] {
        PaletteAuditor.audit(appearance: mode.appearance)
    }

    private var score: Double {
        PaletteAuditor.score(rows)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            table
        }
        .navigationTitle("Palette Audit")
        .toolbar {
            ToolbarItem(placement: .primaryAction) { exportMenu }
        }
        .alert("Export Failed", isPresented: exportErrorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(exportError ?? "")
        }
    }

    private var header: some View {
        HStack(spacing: Spacing.xLarge) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("\(Int(score))%")
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .foregroundStyle(scoreTint)
                Text("pass AA (4.5:1)")
                    .font(Typography.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            Picker("Appearance", selection: $mode) {
                ForEach(AuditMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .fixedSize()
            Spacer()
        }
        .padding(Spacing.large)
    }

    private var table: some View {
        List {
            ForEach(rows) { row in
                HStack(spacing: Spacing.medium) {
                    swatch(row)
                    VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                        Text("\(row.foreground) on \(row.background)").font(Typography.code)
                        Text(row.result.formattedRatio).font(Typography.caption).foregroundStyle(Palette.tertiaryText)
                    }
                    Spacer()
                    Badge(
                        row.result.grade,
                        tint: row.result.passesAANormal ? Palette.success
                            : (row.result.passesAALarge ? Palette.warning : Palette.danger)
                    )
                }
                .padding(.vertical, Spacing.xxSmall)
            }
        }
    }

    private func swatch(_ row: PaletteAuditor.Row) -> some View {
        Text("Aa")
            .font(.headline)
            .foregroundStyle(PaletteAuditor.color(named: row.foreground))
            .frame(width: 44, height: 30)
            .background(PaletteAuditor.color(named: row.background), in: .rect(cornerRadius: Radius.small))
            .overlay(RoundedRectangle(cornerRadius: Radius.small).strokeBorder(Palette.separator, lineWidth: 1))
            .environment(\.colorScheme, mode == .dark ? .dark : .light)
    }

    private var exportMenu: some View {
        Menu {
            ForEach(ReportFormat.allCases) { format in
                Button {
                    export(as: format)
                } label: {
                    Label(format.displayName, systemImage: format.systemImage)
                }
            }
        } label: {
            Label("Export WCAG Report", systemImage: "square.and.arrow.up")
        }
    }

    private var scoreTint: Color {
        score >= 90 ? Palette.success : (score >= 70 ? Palette.warning : Palette.danger)
    }

    private func export(as format: ReportFormat) {
        do {
            let data = try ReportExporter.data(for: PaletteAuditor.makeReport(), format: format)
            if let url = try ReportSaver.save(data, suggestedName: "wcag-audit", format: format) {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        } catch {
            exportError = (error as? any DevKitError)?.message ?? "The report could not be exported."
        }
    }

    private var exportErrorBinding: Binding<Bool> {
        Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })
    }

    enum AuditMode: String, CaseIterable, Identifiable {
        case light, dark
        var id: String { rawValue }
        var title: String { rawValue.capitalized }
        var appearance: NSAppearance {
            NSAppearance(named: self == .dark ? .darkAqua : .aqua) ?? NSAppearance.currentDrawing()
        }
    }
}

/// Computes contrast audits over the design-system palette.
@MainActor
enum PaletteAuditor {
    struct Row: Identifiable, Hashable {
        let id: String
        let foreground: String
        let background: String
        let result: ContrastResult
    }

    static let textTokens: [(name: String, color: Color)] = [
        ("primaryText", Palette.primaryText),
        ("secondaryText", Palette.secondaryText),
        ("tertiaryText", Palette.tertiaryText),
        ("accent", Palette.accent),
    ]

    static let surfaceTokens: [(name: String, color: Color)] = [
        ("windowBackground", Palette.windowBackground),
        ("contentBackground", Palette.contentBackground),
        ("elevatedSurface", Palette.elevatedSurface),
    ]

    static func color(named name: String) -> Color {
        (textTokens + surfaceTokens).first { $0.name == name }?.color ?? .clear
    }

    static func audit(appearance: NSAppearance) -> [Row] {
        var rows: [Row] = []
        for surface in surfaceTokens {
            for text in textTokens {
                guard let result = ColorResolver.contrast(
                    foreground: text.color, background: surface.color, appearance: appearance
                ) else { continue }
                rows.append(Row(
                    id: "\(text.name)-\(surface.name)",
                    foreground: text.name,
                    background: surface.name,
                    result: result
                ))
            }
        }
        return rows
    }

    static func score(_ rows: [Row]) -> Double {
        guard !rows.isEmpty else { return 0 }
        let passing = rows.filter(\.result.passesAANormal).count
        return Double(passing) / Double(rows.count) * 100
    }

    static func makeReport() -> Report {
        let modes: [(String, NSAppearance)] = [
            ("Light", NSAppearance(named: .aqua) ?? .currentDrawing()),
            ("Dark", NSAppearance(named: .darkAqua) ?? .currentDrawing()),
        ]
        var sections: [ReportSection] = []
        var metadata: [ReportKeyValue] = []

        for (title, appearance) in modes {
            let rows = audit(appearance: appearance)
            metadata.append(ReportKeyValue(key: "\(title) AA Pass Rate", value: "\(Int(score(rows)))%"))
            sections.append(ReportSection(title: "\(title) Appearance", blocks: [
                .table(ReportTable(
                    headers: ["Foreground", "Background", "Ratio", "Grade", "AA"],
                    rows: rows.map {
                        [$0.foreground, $0.background, $0.result.formattedRatio, $0.result.grade,
                         $0.result.passesAANormal ? "Pass" : "Fail"]
                    }
                )),
            ]))
        }

        return Report(
            title: "WCAG Palette Audit",
            subtitle: "Design-system text-on-surface contrast.",
            metadata: metadata,
            sections: sections
        )
    }
}
