import Foundation

/// A single structural difference between two JSON documents.
struct JSONDiffEntry: Equatable, Identifiable {
    enum Kind: Equatable {
        case added(JSONValue)
        case removed(JSONValue)
        case changed(old: JSONValue, new: JSONValue)

        var label: String {
            switch self {
            case .added: "Added"
            case .removed: "Removed"
            case .changed: "Changed"
            }
        }
    }

    let id = UUID()
    var path: String
    var kind: Kind

    static func == (lhs: JSONDiffEntry, rhs: JSONDiffEntry) -> Bool {
        lhs.path == rhs.path && lhs.kind == rhs.kind
    }
}

/// Computes a recursive structural diff between two ``JSONValue`` trees.
///
/// Objects are compared key-by-key (keys only on the left are *removed*, keys
/// only on the right are *added*), arrays are compared index-by-index, and
/// mismatched leaves are reported as *changed*.
enum JSONDiffEngine {
    static func diff(_ left: JSONValue, _ right: JSONValue) -> [JSONDiffEntry] {
        var entries: [JSONDiffEntry] = []
        diff(left, right, path: "$", into: &entries)
        return entries
    }

    private static func diff(
        _ left: JSONValue,
        _ right: JSONValue,
        path: String,
        into entries: inout [JSONDiffEntry]
    ) {
        switch (left, right) {
        case let (.object(leftMembers), .object(rightMembers)):
            diffObjects(leftMembers, rightMembers, path: path, into: &entries)
        case let (.array(leftElements), .array(rightElements)):
            diffArrays(leftElements, rightElements, path: path, into: &entries)
        default:
            if left != right {
                entries.append(JSONDiffEntry(path: path, kind: .changed(old: left, new: right)))
            }
        }
    }

    private static func diffObjects(
        _ left: [JSONMember],
        _ right: [JSONMember],
        path: String,
        into entries: inout [JSONDiffEntry]
    ) {
        // Left keys drive order; report removals and recurse into shared keys.
        for member in left {
            let childPath = "\(path).\(member.key)"
            if let counterpart = right.first(where: { $0.key == member.key }) {
                diff(member.value, counterpart.value, path: childPath, into: &entries)
            } else {
                entries.append(JSONDiffEntry(path: childPath, kind: .removed(member.value)))
            }
        }
        // Keys present only on the right are additions.
        for member in right where !left.contains(where: { $0.key == member.key }) {
            entries.append(JSONDiffEntry(path: "\(path).\(member.key)", kind: .added(member.value)))
        }
    }

    private static func diffArrays(
        _ left: [JSONValue],
        _ right: [JSONValue],
        path: String,
        into entries: inout [JSONDiffEntry]
    ) {
        let shared = min(left.count, right.count)
        for index in 0..<shared {
            diff(left[index], right[index], path: "\(path)[\(index)]", into: &entries)
        }
        for index in shared..<left.count {
            entries.append(JSONDiffEntry(path: "\(path)[\(index)]", kind: .removed(left[index])))
        }
        for index in shared..<right.count {
            entries.append(JSONDiffEntry(path: "\(path)[\(index)]", kind: .added(right[index])))
        }
    }
}
