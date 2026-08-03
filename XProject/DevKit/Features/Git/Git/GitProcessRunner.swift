import Foundation

/// Runs the `git` executable and returns its standard output.
///
/// Execution happens on a detached task so no actor is blocked. A non-zero exit
/// status is surfaced as ``GitError/commandFailed(command:status:stderr:)``.
enum GitProcessRunner {
    /// The git executable. `/usr/bin/git` is the developer-tools shim present on
    /// every macOS install.
    static let executablePath = "/usr/bin/git"

    static func run(_ arguments: [String]) async throws -> String {
        try await Task.detached(priority: .userInitiated) { () throws -> String in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: executablePath)
            process.arguments = arguments

            let outputPipe = Pipe()
            let errorPipe = Pipe()
            process.standardOutput = outputPipe
            process.standardError = errorPipe

            do {
                try process.run()
            } catch {
                throw GitError.gitNotFound
            }

            let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()

            let output = String(decoding: outputData, as: UTF8.self)
            guard process.terminationStatus == 0 else {
                let stderr = String(decoding: errorData, as: UTF8.self)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                throw GitError.commandFailed(
                    command: arguments.joined(separator: " "),
                    status: process.terminationStatus,
                    stderr: stderr
                )
            }
            return output
        }.value
    }
}
