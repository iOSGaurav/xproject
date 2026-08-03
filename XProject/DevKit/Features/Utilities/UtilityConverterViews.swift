import SwiftUI
import AppKit

/// Converts between Unix timestamps and calendar dates.
struct TimestampToolView: View {
    @State private var date = Date()
    @State private var unixInput = ""

    private static let utcFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss 'UTC'"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter
    }()

    var body: some View {
        UtilityLayout(title: "Timestamp", subtitle: "Convert between Unix time and dates.") {
            HStack(spacing: Spacing.large) {
                DatePicker("Date", selection: $date)
                    .datePickerStyle(.field)
                    .labelsHidden()
                Button("Now") { date = Date() }
            }

            HStack {
                TextField("Unix seconds", text: $unixInput)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
                Button("Apply") {
                    if let seconds = Double(unixInput.trimmingCharacters(in: .whitespaces)) {
                        date = Date(timeIntervalSince1970: seconds)
                    }
                }
            }

            VStack(spacing: Spacing.small) {
                labeled("Unix (seconds)", "\(Int(date.timeIntervalSince1970))")
                labeled("Unix (millis)", "\(Int(date.timeIntervalSince1970 * 1000))")
                labeled("ISO 8601", date.ISO8601Format())
                labeled("UTC", Self.utcFormatter.string(from: date))
                labeled("Local", date.formatted(date: .abbreviated, time: .standard))
            }
        }
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(title).font(Typography.caption).foregroundStyle(.secondary)
            ResultField(value: value)
        }
    }
}

/// Picks a color and shows its representations across formats.
struct ColorToolView: View {
    @State private var color = Color.blue

    var body: some View {
        UtilityLayout(title: "Color", subtitle: "Convert a color between hex, RGB, and HSB.") {
            ColorPicker("Color", selection: $color, supportsOpacity: true)
                .labelsHidden()
                .scaleEffect(2, anchor: .leading)
                .frame(height: 44)

            let info = Self.info(for: color)
            VStack(spacing: Spacing.small) {
                labeled("HEX", info.hex)
                labeled("RGB", info.rgb)
                labeled("HSB", info.hsb)
            }
        }
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(title).font(Typography.caption).foregroundStyle(.secondary)
            ResultField(value: value)
        }
    }

    private static func info(for color: Color) -> (hex: String, rgb: String, hsb: String) {
        let resolved = NSColor(color).usingColorSpace(.sRGB) ?? .black
        let r = resolved.redComponent
        let g = resolved.greenComponent
        let b = resolved.blueComponent

        let hex = String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
        let rgb = "rgb(\(Int(r * 255)), \(Int(g * 255)), \(Int(b * 255)))"

        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        resolved.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        let hsb = String(
            format: "hsb(%.0f°, %.0f%%, %.0f%%)",
            hue * 360, saturation * 100, brightness * 100
        )
        return (hex, rgb, hsb)
    }
}
