import Foundation

/// Runs subprocesses on a plugin's behalf.
///
/// Execution happens on a detached task so the caller's actor is never blocked.
/// Standard output and error are captured in full.
///
/// - Note: When the host app runs under App Sandbox, launching arbitrary
///   executables requires appropriate entitlements; without them `run` throws a
///   launch failure, which the caller surfaces as a permission-style error.
enum ProcessRunner {
    static func run(_ invocation: PluginProcessInvocation) async throws -> PluginProcessResult {
        try await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: invocation.executablePath)
            process.arguments = invocation.arguments

            if let workingDirectory = invocation.workingDirectory {
                process.currentDirectoryURL = URL(fileURLWithPath: workingDirectory)
            }
            if !invocation.environment.isEmpty {
                process.environment = ProcessInfo.processInfo.environment
                    .merging(invocation.environment) { _, override in override }
            }

            let outputPipe = Pipe()
            let errorPipe = Pipe()
            process.standardOutput = outputPipe
            process.standardError = errorPipe

            do {
                try process.run()
            } catch {
                throw PluginError.loadFailed(
                    reason: "Failed to launch \(invocation.executablePath): \(error)"
                )
            }

            let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()

            return PluginProcessResult(
                standardOutput: String(decoding: outputData, as: UTF8.self),
                standardError: String(decoding: errorData, as: UTF8.self),
                exitCode: process.terminationStatus
            )
        }.value
    }
}
