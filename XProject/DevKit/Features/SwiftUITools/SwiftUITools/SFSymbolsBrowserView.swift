import SwiftUI

/// A browser for the curated SF Symbols catalog with live weight, rendering, and
/// size controls, and copy-to-clipboard.
struct SFSymbolsBrowserView: View {
    @State private var query = ""
    @State private var selected = "star.circle"
    @State private var weight: SymbolWeight = .regular
    @State private var rendering: SymbolRendering = .monochrome
    @State private var size: Double = 28

    private enum SymbolWeight: String, CaseIterable, Identifiable {
        case light, regular, medium, semibold, bold, heavy
        var id: String { rawValue }
        var weight: Font.Weight {
            switch self {
            case .light: .light
            case .regular: .regular
            case .medium: .medium
            case .semibold: .semibold
            case .bold: .bold
            case .heavy: .heavy
            }
        }
    }

    private enum SymbolRendering: String, CaseIterable, Identifiable {
        case monochrome, hierarchical, palette, multicolor
        var id: String { rawValue }
        var mode: SymbolRenderingMode {
            switch self {
            case .monochrome: .monochrome
            case .hierarchical: .hierarchical
            case .palette: .palette
            case .multicolor: .multicolor
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            controls
            Divider()
            grid
        }
        .navigationTitle("SF Symbols")
        .searchable(text: $query, placement: .toolbar, prompt: "Filter symbols…")
    }

    private var controls: some View {
        HStack(spacing: Spacing.large) {
            styledSymbol(selected)
                .font(.system(size: 44, weight: weight.weight))
                .frame(width: 72, height: 72)
                .background(Palette.contentBackground, in: .rect(cornerRadius: Radius.medium))

            VStack(alignment: .leading, spacing: Spacing.small) {
                HStack(spacing: Spacing.small) {
                    Text(selected).font(Typography.code)
                    Button("Copy", systemImage: "doc.on.doc") { Clipboard.copy(selected) }
                        .buttonStyle(.borderless)
                }
                HStack(spacing: Spacing.medium) {
                    Picker("Weight", selection: $weight) {
                        ForEach(SymbolWeight.allCases) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    .fixedSize()
                    Picker("Rendering", selection: $rendering) {
                        ForEach(SymbolRendering.allCases) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    .fixedSize()
                }
                HStack(spacing: Spacing.small) {
                    Text("Size").font(Typography.caption).foregroundStyle(Palette.secondaryText)
                    Slider(value: $size, in: 16 ... 48)
                    Text("\(Int(size))pt").font(Typography.caption.monospacedDigit())
                }
            }
            Spacer()
        }
        .padding(Spacing.large)
    }

    private var grid: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.large, pinnedViews: [.sectionHeaders]) {
                ForEach(SFSymbolCatalog.filtered(query: query)) { category in
                    Section {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: Spacing.small)], spacing: Spacing.small) {
                            ForEach(category.symbols, id: \.self) { symbol in
                                cell(symbol)
                            }
                        }
                    } header: {
                        SectionHeader(category.name)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, Spacing.xSmall)
                            .background(Palette.windowBackground)
                    }
                }
            }
            .padding(Spacing.large)
        }
    }

    private func cell(_ symbol: String) -> some View {
        Button {
            selected = symbol
            Clipboard.copy(symbol)
        } label: {
            VStack(spacing: Spacing.xSmall) {
                styledSymbol(symbol)
                    .font(.system(size: 24, weight: weight.weight))
                    .frame(height: 30)
                Text(symbol)
                    .font(.system(size: 9))
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.small)
            .background(
                symbol == selected ? Palette.selection : Color.clear,
                in: .rect(cornerRadius: Radius.small)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Copy “\(symbol)”")
    }

    @ViewBuilder
    private func styledSymbol(_ symbol: String) -> some View {
        let image = Image(systemName: symbol).symbolRenderingMode(rendering.mode)
        switch rendering {
        case .palette:
            image.foregroundStyle(Palette.accent, Palette.secondaryText)
        case .monochrome, .hierarchical:
            image.foregroundStyle(Palette.accent)
        case .multicolor:
            image
        }
    }
}
