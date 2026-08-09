import SwiftUI

/// A shared host-entry bar with a run button, used by every network tool.
struct HostRunBar: View {
    @Binding var host: String
    var placeholder = "example.com"
    var isRunning: Bool
    let run: () -> Void

    var body: some View {
        HStack(spacing: Spacing.small) {
            TextField(placeholder, text: $host)
                .textFieldStyle(.roundedBorder)
                .font(Typography.code)
                .onSubmit(run)
            Button(action: run) {
                if isRunning {
                    ProgressView().controlSize(.small)
                } else {
                    Text("Run")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(host.trimmingCharacters(in: .whitespaces).isEmpty || isRunning)
        }
        .padding(Spacing.large)
    }
}
