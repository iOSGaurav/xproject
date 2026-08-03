import SwiftUI

/// Encodes and decodes Base64.
struct Base64ToolView: View {
    @State private var input = ""
    @State private var mode: Mode = .encode

    enum Mode: String, CaseIterable, Identifiable {
        case encode, decode
        var id: String { rawValue }
        var title: String { rawValue.capitalized }
    }

    private var output: String {
        switch mode {
        case .encode: Base64Codec.encode(input)
        case .decode: Base64Codec.decode(input) ?? "⚠︎ Not valid Base64"
        }
    }

    var body: some View {
        UtilityLayout(title: "Base64", subtitle: "Encode or decode Base64 text.") {
            Picker("Mode", selection: $mode) {
                ForEach(Mode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(width: 220)

            editor("Input", text: $input)
            Text("Output").font(Typography.headline)
            ResultField(value: output, isMultiline: true)
        }
    }

    private func editor(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text(title).font(Typography.headline)
            TextEditor(text: text)
                .font(Typography.code)
                .frame(minHeight: 120)
                .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
        }
    }
}

/// Computes hashes of text across several algorithms.
struct HashToolView: View {
    @State private var input = ""

    var body: some View {
        UtilityLayout(title: "Hash", subtitle: "MD5, SHA-1, and SHA-2 digests of your text.") {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text("Input").font(Typography.headline)
                TextEditor(text: $input)
                    .font(Typography.code)
                    .frame(minHeight: 100)
                    .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
            }

            ForEach(HashAlgorithm.allCases) { algorithm in
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text(algorithm.title).font(Typography.caption).foregroundStyle(.secondary)
                    ResultField(value: input.isEmpty ? "" : algorithm.hash(input))
                }
            }
        }
    }
}

/// Decodes (does not verify) a JWT into its header and payload.
struct JWTToolView: View {
    @State private var token = ""

    private var decoded: DecodedJWT? { JWTDecoder.decode(token) }

    var body: some View {
        UtilityLayout(title: "JWT Decoder", subtitle: "Inspect a JSON Web Token. Signatures are not verified.") {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text("Token").font(Typography.headline)
                TextEditor(text: $token)
                    .font(Typography.codeSmall)
                    .frame(minHeight: 100)
                    .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Palette.separator))
            }

            if let decoded {
                labeledJSON("Header", decoded.header)
                labeledJSON("Payload", decoded.payload)
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text("Signature").font(Typography.caption).foregroundStyle(.secondary)
                    ResultField(value: decoded.signature)
                }
            } else if !token.isEmpty {
                Text("⚠︎ Not a valid JWT (expected three dot-separated segments).")
                    .foregroundStyle(Palette.danger)
            }
        }
    }

    private func labeledJSON(_ title: String, _ json: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(title).font(Typography.caption).foregroundStyle(.secondary)
            ResultField(value: json, isMultiline: true)
        }
    }
}
