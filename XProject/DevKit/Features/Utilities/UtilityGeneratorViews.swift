import SwiftUI

/// Generates one or more UUIDs with formatting options.
struct UUIDToolView: View {
    @State private var count = 5
    @State private var uppercase = false
    @State private var hyphenated = true
    @State private var results: [String] = []

    var body: some View {
        UtilityLayout(title: "UUID Generator", subtitle: "Generate RFC 4122 version-4 identifiers.") {
            HStack(spacing: Spacing.large) {
                Stepper("Count: \(count)", value: $count, in: 1...100)
                Toggle("Uppercase", isOn: $uppercase)
                Toggle("Hyphens", isOn: $hyphenated)
                Spacer()
                Button("Generate", action: generate)
                    .buttonStyle(.borderedProminent)
            }

            VStack(spacing: Spacing.small) {
                ForEach(results, id: \.self) { value in
                    ResultField(value: value)
                }
            }
        }
        .onAppear(perform: generate)
        .onChange(of: uppercase) { _, _ in generate() }
        .onChange(of: hyphenated) { _, _ in generate() }
    }

    private func generate() {
        results = UUIDFactory.generate(count: count, uppercase: uppercase, hyphenated: hyphenated)
    }
}

/// Generates a random password from a configurable character pool.
struct PasswordToolView: View {
    @State private var options = PasswordOptions()
    @State private var password = ""

    var body: some View {
        UtilityLayout(title: "Password Generator", subtitle: "Cryptographically-random passwords.") {
            ResultField(value: password)

            VStack(alignment: .leading, spacing: Spacing.medium) {
                HStack {
                    Text("Length: \(options.length)")
                        .frame(width: 100, alignment: .leading)
                    Slider(value: lengthBinding, in: 6...64, step: 1)
                }
                Toggle("Lowercase (a–z)", isOn: $options.lowercase)
                Toggle("Uppercase (A–Z)", isOn: $options.uppercase)
                Toggle("Digits (0–9)", isOn: $options.digits)
                Toggle("Symbols (!@#…)", isOn: $options.symbols)

                Button("Generate", action: generate)
                    .buttonStyle(.borderedProminent)
            }
        }
        .onAppear(perform: generate)
        .onChange(of: options) { _, _ in generate() }
    }

    private var lengthBinding: Binding<Double> {
        Binding(get: { Double(options.length) }, set: { options.length = Int($0) })
    }

    private func generate() {
        password = PasswordGenerator.generate(options)
    }
}

/// Renders a QR code for arbitrary text.
struct QRCodeToolView: View {
    @State private var text = "https://devkit.dev"

    var body: some View {
        UtilityLayout(title: "QR Code", subtitle: "Encode text or a URL as a QR code.") {
            TextField("Text or URL", text: $text, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...4)

            if let image = QRCodeGenerator.image(for: text) {
                Image(nsImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 240, height: 240)
                    .padding(Spacing.medium)
                    .background(Color.white, in: .rect(cornerRadius: Radius.medium))
            } else {
                EmptyStateView(
                    title: "Nothing to Encode",
                    systemImage: "qrcode",
                    message: "Enter some text to generate a QR code."
                )
                .frame(height: 240)
            }
        }
    }
}
