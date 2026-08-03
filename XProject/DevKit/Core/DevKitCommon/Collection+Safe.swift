import Foundation

public extension Collection {
    /// Returns the element at `index` if it is within bounds, otherwise `nil`.
    /// Eliminates a common source of out-of-range crashes.
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

public extension Sequence {
    /// Sorts by a comparable key path, honoring an explicit sort order.
    func sorted<Value: Comparable>(
        by keyPath: KeyPath<Element, Value>,
        order: SortOrder = .forward
    ) -> [Element] {
        sorted { lhs, rhs in
            switch order {
            case .forward: lhs[keyPath: keyPath] < rhs[keyPath: keyPath]
            case .reverse: lhs[keyPath: keyPath] > rhs[keyPath: keyPath]
            }
        }
    }

    /// Groups elements into a dictionary keyed by a derived value, preserving
    /// encounter order within each bucket.
    func grouped<Key: Hashable>(by key: (Element) -> Key) -> [Key: [Element]] {
        reduce(into: [Key: [Element]]()) { result, element in
            result[key(element), default: []].append(element)
        }
    }
}

public extension Sequence where Element: Hashable {
    /// Returns the elements with duplicates removed, preserving first-seen order.
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
