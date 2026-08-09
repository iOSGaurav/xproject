import Foundation

/// A named group of SF Symbols.
struct SFSymbolCategory: Identifiable, Hashable {
    let name: String
    let symbols: [String]
    var id: String { name }
}

/// A curated catalog of common SF Symbols.
///
/// SF Symbols has no public enumeration API, so this is a hand-picked, verified
/// subset organized by theme — enough to browse, preview, and copy the names
/// developers reach for most, without shipping a private symbol dump.
enum SFSymbolCatalog {
    static let categories: [SFSymbolCategory] = [
        SFSymbolCategory(name: "Interface", symbols: [
            "house", "gearshape", "gearshape.2", "slider.horizontal.3", "square.grid.2x2",
            "sidebar.left", "sidebar.right", "rectangle.on.rectangle", "macwindow",
            "menucard", "list.bullet", "list.dash", "line.3.horizontal", "ellipsis",
            "ellipsis.circle", "plus", "minus", "xmark", "checkmark", "chevron.right",
            "chevron.left", "chevron.up", "chevron.down", "arrow.up", "arrow.down",
        ]),
        SFSymbolCategory(name: "Communication", symbols: [
            "bell", "bell.badge", "bell.slash", "envelope", "envelope.open", "paperplane",
            "message", "bubble.left", "bubble.right", "phone", "phone.fill", "video",
            "mic", "mic.slash", "megaphone", "quote.bubble", "text.bubble",
        ]),
        SFSymbolCategory(name: "Editing", symbols: [
            "pencil", "pencil.circle", "square.and.pencil", "trash", "folder", "folder.badge.plus",
            "doc", "doc.text", "doc.on.doc", "doc.richtext", "scissors", "paperclip",
            "highlighter", "textformat", "bold", "italic", "underline", "textformat.size",
        ]),
        SFSymbolCategory(name: "Media", symbols: [
            "play", "play.fill", "pause", "pause.fill", "stop", "stop.fill", "backward",
            "forward", "speaker.wave.2", "speaker.slash", "photo", "photo.on.rectangle",
            "camera", "video.fill", "waveform", "music.note", "film", "record.circle",
        ]),
        SFSymbolCategory(name: "Devices", symbols: [
            "iphone", "ipad", "macbook", "desktopcomputer", "applewatch", "airpods",
            "keyboard", "printer", "display", "cpu", "memorychip", "internaldrive",
            "externaldrive", "server.rack", "network", "wifi", "antenna.radiowaves.left.and.right",
        ]),
        SFSymbolCategory(name: "Nature & Weather", symbols: [
            "sun.max", "moon", "moon.stars", "cloud", "cloud.rain", "cloud.bolt",
            "snowflake", "wind", "flame", "drop", "leaf", "tree", "tortoise", "hare",
            "ant", "ladybug", "bird", "fish", "pawprint",
        ]),
        SFSymbolCategory(name: "Commerce & Health", symbols: [
            "cart", "bag", "creditcard", "dollarsign.circle", "giftcard", "tag",
            "banknote", "chart.line.uptrend.xyaxis", "chart.bar", "chart.pie",
            "heart", "heart.fill", "cross.case", "pills", "bandage", "stethoscope",
        ]),
        SFSymbolCategory(name: "Status", symbols: [
            "checkmark.circle", "checkmark.seal", "xmark.circle", "xmark.octagon",
            "exclamationmark.triangle", "exclamationmark.circle", "info.circle",
            "questionmark.circle", "bolt", "bolt.slash", "star", "star.fill",
            "flag", "hand.thumbsup", "hand.thumbsdown", "lock", "lock.open", "key",
        ]),
        SFSymbolCategory(name: "Developer", symbols: [
            "hammer", "wrench.and.screwdriver", "ladybug", "terminal", "curlybraces",
            "chevron.left.forwardslash.chevron.right", "puzzlepiece.extension", "shippingbox",
            "cube", "square.stack.3d.up", "arrow.triangle.branch", "arrow.triangle.pull",
            "point.3.connected.trianglepath.dotted", "function", "command", "option",
        ]),
    ]

    static let allSymbols: [String] = categories.flatMap(\.symbols)

    /// Categories filtered to symbols matching `query` (case-insensitive
    /// substring), dropping empty groups. An empty query returns everything.
    static func filtered(query: String) -> [SFSymbolCategory] {
        let trimmed = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !trimmed.isEmpty else { return categories }
        return categories.compactMap { category in
            let matches = category.symbols.filter { $0.contains(trimmed) }
            return matches.isEmpty ? nil : SFSymbolCategory(name: category.name, symbols: matches)
        }
    }
}
