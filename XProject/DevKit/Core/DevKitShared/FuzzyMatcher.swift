import Foundation

/// A small, dependency-free fuzzy subsequence matcher used by the command
/// palette and global search.
///
/// A candidate matches a query when the query's characters appear in order
/// (not necessarily contiguously) within the candidate. Matches are scored so
/// better hits — contiguous runs, matches at word boundaries, and matches at the
/// very start — rank higher, mirroring the feel of editors like VS Code and
/// tools like Raycast.
public enum FuzzyMatcher {
    /// Scores `query` against `candidate`, returning `nil` when there is no
    /// match. An empty query matches everything with a neutral score of `0`.
    public static func score(query: String, candidate: String) -> Int? {
        let queryChars = Array(query.lowercased())
        guard !queryChars.isEmpty else { return 0 }
        let candidateChars = Array(candidate.lowercased())
        guard candidateChars.count >= queryChars.count else { return nil }

        var total = 0
        var queryIndex = 0
        var previousMatch = -1

        for (index, character) in candidateChars.enumerated() where queryIndex < queryChars.count {
            guard character == queryChars[queryIndex] else { continue }

            var points = 1
            if previousMatch == index - 1 { points += 4 } // contiguous run
            if index == 0 { points += 6 } // matches the very start
            else if Self.isBoundary(candidateChars[index - 1]) { points += 4 } // word boundary

            total += points
            previousMatch = index
            queryIndex += 1
        }

        return queryIndex == queryChars.count ? total : nil
    }

    /// The best score of `query` across several candidate strings (e.g. a title
    /// plus keywords), or `nil` if none match.
    public static func bestScore(query: String, candidates: [String]) -> Int? {
        candidates.compactMap { score(query: query, candidate: $0) }.max()
    }

    private static func isBoundary(_ character: Character) -> Bool {
        character == " " || character == "." || character == "/"
            || character == "_" || character == "-" || character == ":"
    }
}
