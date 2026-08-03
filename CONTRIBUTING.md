# Contributing to XProject

Thanks for helping improve XProject. This guide keeps contributions predictable and easy to review.

## Development Setup

1. Fork and clone the repository.
2. Open `XProject/XProject.xcodeproj` in Xcode.
3. Select the `XProject` scheme for the macOS app or `DevKit` for the Swift package.
4. Build the selected scheme before making changes so local environment issues are visible early.

## Workflow

1. Create a focused branch from the default branch.
2. Keep changes scoped to one feature, fix, or cleanup.
3. Follow the existing Swift and SwiftUI style in nearby files.
4. Add or update tests when changing behavior, shared infrastructure, or public interfaces.
5. Update documentation when the change affects setup, architecture, user-facing behavior, or extension points.

## Code Guidelines

- Prefer SwiftUI patterns and Swift concurrency with `async` and `await`.
- Keep module boundaries clear between `Core`, `DesignSystem`, `Features`, and `Plugin`.
- Put public contracts in interface targets and implementation details in feature targets.
- Avoid force unwrapping unless a value is statically guaranteed.
- Keep comments short and reserve them for non-obvious logic.

## Validation

Before opening a pull request, run the checks that match your change:

- Build the `XProject` scheme for app-level changes.
- Build the `DevKit` package for package-only changes.
- Run related unit tests when modifying business logic, parsing, networking, persistence, plugin runtime, or shared utilities.
- Manually verify UI changes in the macOS app when touching SwiftUI views.

If a check cannot be run, mention that in the pull request with the reason.

## Pull Requests

Use the pull request template and include:

- A short summary of what changed.
- Related issue links, if applicable.
- Screenshots or screen recordings for UI changes.
- The validation performed.
- Notes about follow-up work or known limitations.

## Issues

Use the issue templates when reporting bugs or requesting features. Include enough context for maintainers to reproduce, prioritize, and evaluate the request.

## License

By contributing to XProject, you agree that your contributions will be licensed under the MIT License.
