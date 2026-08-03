import Foundation

/// Resolves plugin dependencies into a safe activation order.
///
/// Given the set of installed plugins and each one's declared dependencies, the
/// resolver verifies that every dependency exists and satisfies its version
/// requirement, detects cycles, and returns a topological order in which
/// plugins can be activated (dependencies before dependents).
public struct DependencyResolver: Sendable {
    /// One plugin in the resolution graph.
    public struct Node: Sendable, Hashable {
        public let id: String
        public let version: SemanticVersion
        public let dependencies: [Requirement]

        public init(id: String, version: SemanticVersion, dependencies: [Requirement]) {
            self.id = id
            self.version = version
            self.dependencies = dependencies
        }
    }

    /// A single dependency edge: a target id and the acceptable versions.
    public struct Requirement: Sendable, Hashable {
        public let id: String
        public let requirement: VersionRequirement

        public init(id: String, requirement: VersionRequirement) {
            self.id = id
            self.requirement = requirement
        }
    }

    /// Failures that can arise during resolution.
    public enum ResolutionError: DevKitError {
        case missingDependency(dependent: String, missing: String)
        case versionConflict(dependent: String, dependency: String, required: String, found: String)
        case cycle(involving: [String])

        public var code: String {
            switch self {
            case .missingDependency: "plugin.resolve.missingDependency"
            case .versionConflict: "plugin.resolve.versionConflict"
            case .cycle: "plugin.resolve.cycle"
            }
        }

        public var message: String {
            switch self {
            case let .missingDependency(dependent, missing):
                "‘\(dependent)’ depends on ‘\(missing)’, which is not installed."
            case let .versionConflict(dependent, dependency, required, found):
                "‘\(dependent)’ requires ‘\(dependency)’ \(required), but \(found) is installed."
            case let .cycle(involving):
                "A dependency cycle exists between: \(involving.joined(separator: " → "))."
            }
        }
    }

    public init() {}

    /// Returns the plugin ids in activation order (dependencies first).
    ///
    /// - Throws: ``ResolutionError`` if a dependency is missing, a version
    ///   conflicts, or a cycle is present.
    public func resolve(_ nodes: [Node]) throws -> [String] {
        let byID = Dictionary(uniqueKeysWith: nodes)

        // Validate existence and version compatibility of every edge.
        for node in nodes {
            for dependency in node.dependencies {
                guard let target = byID[dependency.id] else {
                    throw ResolutionError.missingDependency(
                        dependent: node.id,
                        missing: dependency.id
                    )
                }
                guard dependency.requirement.isSatisfied(by: target.version) else {
                    throw ResolutionError.versionConflict(
                        dependent: node.id,
                        dependency: dependency.id,
                        required: dependency.requirement.description,
                        found: target.version.description
                    )
                }
            }
        }

        // Depth-first topological sort with cycle detection.
        var order: [String] = []
        var permanent = Set<String>()
        var inProgress: [String] = []
        var inProgressSet = Set<String>()

        func visit(_ id: String) throws {
            if permanent.contains(id) { return }
            if inProgressSet.contains(id) {
                let cycleStart = inProgress.firstIndex(of: id) ?? inProgress.startIndex
                throw ResolutionError.cycle(involving: Array(inProgress[cycleStart...]) + [id])
            }
            inProgress.append(id)
            inProgressSet.insert(id)
            for dependency in byID[id]?.dependencies ?? [] {
                try visit(dependency.id)
            }
            inProgress.removeLast()
            inProgressSet.remove(id)
            permanent.insert(id)
            order.append(id)
        }

        for node in nodes {
            try visit(node.id)
        }
        return order
    }
}

private extension Dictionary where Key == String, Value == DependencyResolver.Node {
    init(uniqueKeysWith nodes: [DependencyResolver.Node]) {
        self.init(nodes.map { ($0.id, $0) }, uniquingKeysWith: { _, latest in latest })
    }
}
