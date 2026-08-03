import Foundation

public extension String {
    /// The string with leading and trailing whitespace and newlines removed.
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// `nil` when the string is empty or only whitespace, otherwise `self`.
    /// Useful for normalizing optional text fields.
    var nilIfBlank: String? {
        trimmed.isEmpty ? nil : self
    }

    /// Truncates to at most `length` characters, appending an ellipsis when the
    /// string was shortened.
    func truncated(to length: Int, ellipsis: String = "…") -> String {
        guard count > length else { return self }
        return String(prefix(length)).trimmed + ellipsis
    }

    /// A filesystem- and URL-safe slug derived from the string.
    var slugified: String {
        let allowed = CharacterSet(charactersIn:
            "abcdefghijklmnopqrstuvwxyz0123456789-")
        let lowered = lowercased().replacingOccurrences(of: " ", with: "-")
        return String(lowered.unicodeScalars.filter { allowed.contains($0) })
    }
}
