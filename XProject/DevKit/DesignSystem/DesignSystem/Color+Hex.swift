import SwiftUI

public extension Color {
    /// Creates a color from a hex string such as `"#0A84FF"` or `"0A84FF"`.
    ///
    /// Supports 6-digit (RRGGBB) and 8-digit (RRGGBBAA) forms. Falls back to
    /// clear for malformed input so a bad token never crashes the UI.
    init(hex: String) {
        let sanitized = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var value: UInt64 = 0
        guard Scanner(string: sanitized).scanHexInt64(&value) else {
            self = .clear
            return
        }

        let red, green, blue, alpha: Double
        switch sanitized.count {
        case 6:
            red = Double((value & 0xFF0000) >> 16) / 255
            green = Double((value & 0x00FF00) >> 8) / 255
            blue = Double(value & 0x0000FF) / 255
            alpha = 1
        case 8:
            red = Double((value & 0xFF00_0000) >> 24) / 255
            green = Double((value & 0x00FF_0000) >> 16) / 255
            blue = Double((value & 0x0000_FF00) >> 8) / 255
            alpha = Double(value & 0x0000_00FF) / 255
        default:
            self = .clear
            return
        }

        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
