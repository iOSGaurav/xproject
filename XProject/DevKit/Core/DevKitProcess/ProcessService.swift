import Foundation

/// The result of running an external process.
public struct ProcessResult: Sendable {
    public let exitCode: Int32
    public let standardOutput: String
    public let standardError: String

    public var succeeded: Bool { exitCode == 0 }

    public init(exitCode: Int32, standardOutput: String, standardError: String) {
        self.exitCode = exitCode
        self.standardOutput = standardOutput
        self.standardError = standardError
    }
}

/// Failures raised when launching or running a process.
public enum ProcessServiceError: DevKitError {
    case launchFailed(String)
    case nonZeroExit(code: Int32, message: String)

    public var code: String {
        switch self {
        case .launchFailed: "process.launchFailed"
        case .nonZeroExit: "process.nonZeroExit"
        }
    }

    public var message: String {
        switch self {
        case let .launchFailed(reason): "Could not launch the command: \(reason)"
        case let .nonZeroExit(code, message):
            message.isEmpty ? "The command failed (exit \(code))." : message
        }
    }
}

/// A minimal, reusable async wrapper over `Foundation.Process`.
///
/// The whole run happens inside a detached task, where the process, its pipes,
/// and the concurrent pipe reads stay confined — so no non-`Sendable` AppKit or
/// Foundation handle ever crosses a concurrency boundary. Both pipes are drained
/// concurrently to avoid the classic deadlock when output exceeds the pipe
/// buffer.
public enum ProcessService {
    /// Runs `executablePath` with `arguments` and returns its result.
    public static func run(
        executablePath: String,
        arguments: [String],
        currentDirectory: URL? = nil
    ) async throws -> ProcessResult {
        try await Task.detached(priority: .userInitiated) {
            try runSynchronously(
                executablePath: executablePath,
                arguments: arguments,
                currentDirectory: currentDirectory
            )
        }.value
    }

    /// Runs a command and returns trimmed standard output, throwing on a non-zero
    /// exit code (with standard error as the message).
    public static func output(
        executablePath: String,
        arguments: [String],
        currentDirectory: URL? = nil
    ) async throws -> String {
        let result = try await run(
            executablePath: executablePath,
            arguments: arguments,
            currentDirectory: currentDirectory
        )
        guard result.succeeded else {
            throw ProcessServiceError.nonZeroExit(
                code: result.exitCode,
                message: result.standardError.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        return result.standardOutput
    }

    private static func runSynchronously(
        executablePath: String,
        arguments: [String],
        currentDirectory: URL?
    ) throws -> ProcessResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        if let currentDirectory { process.currentDirectoryURL = currentDirectory }

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        do {
            try process.run()
        } catch {
            throw ProcessServiceError.launchFailed(String(describing: error))
        }

        var outputData = Data()
        var errorData = Data()
        let group = DispatchGroup()
        let queue = DispatchQueue(label: "dev.devkit.process.read", attributes: .concurrent)

        group.enter()
        queue.async {
            outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            group.leave()
        }
        group.enter()
        queue.async {
            errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()
            group.leave()
        }

        process.waitUntilExit()
        group.wait()

        return ProcessResult(
            exitCode: process.terminationStatus,
            standardOutput: String(decoding: outputData, as: UTF8.self),
            standardError: String(decoding: errorData, as: UTF8.self)
        )
    }
}
