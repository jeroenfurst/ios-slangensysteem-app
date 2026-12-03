# Agent instructions: personal Slangenwissel repository

## Ownership and scope

- The only project repository is `https://github.com/jeroenfurst/ios-slangensysteem-app`. It is a personal project, intended to be **public** so standard GitHub-hosted runners are free.
- Unrelated to any employer. Never use employer organizations, Azure DevOps, runners, credentials, secrets, subscriptions, service accounts or AI credits. Commit with the personal GitHub noreply identity (`git -c user.email=… commit`) when the global Git config holds a work address.
- Standard GitHub-hosted runners only (`ubuntu-24.04` preflight, `macos-26-intel` simulator and TestFlight). No self-hosted or larger runners (they are billed even for public repositories), no Copilot CLI, agent actions or paid AI APIs in workflows.
- Never change billing, repository visibility, enable paid services or dispatch a release without explicit owner approval.
- Public repository: never commit a team ID, bundle ID of the real app, signing material, `Config/Local.xcconfig`, personal data or player names of real children (also not in tests or screenshots).

## Product boundaries

- Fully offline. SwiftData stores teams, players and games on the device only. No backend, login, analytics, tracking or network permission. Adding any of these changes the App Store privacy answers: ask first.
- The rotation is the official NBB "Wisseltechniek U8-U10-U12" for 6 to 12 players. Never invent a schedule for other counts. `SnakePatterns.swift` and `Tests/Domain/Fixtures/official-patterns.json` are transcribed independently from the PDF; change both only against a new primary source, and the verifier checks they match.
- Injury substitutions change only the period in which they happen; the official schedule is never rewritten.
- Line-up strategies (`LineupOptimizer`) only choose which player takes which NBB row; they never alter the pattern.
- Free vs Premium: free keeps at most `PremiumRules.freeGameLimit` (3) games and only the coach's own order. Premium is one non-consumable in-app purchase (`slangenwissel.premium`, StoreKit 2, verified on device, no server). Existing games above the limit are never deleted; only creating new ones is blocked. Premium-only data (player skill) stays stored if premium is lost, it is just not used.
- Finished games are read-only (`Game.isLocked`) until the coach reopens them; the review is given once when finishing and kept on reopen.

## Validation order

1. `python scripts/generate_project.py` after adding/removing Swift files; `python scripts/localizations.py` after editing strings; `python scripts/generate_assets.py` after changing colors or the logo. Never hand-edit generated files.
2. `python scripts/verify_structure.py` (project membership, plists, scheme, localization parity and literal keys, ternary-literal localization bug, assets, NBB patterns vs fixture, optional new SwiftData fields).
3. `python -m unittest discover -s scripts/ci/tests -v` for CI changes.
4. `git diff --check`; inspect the diff for secrets and line-ending-only changes.
5. Because Swift cannot compile on Windows, have a fresh reviewer read the diff as a compiler would (symbols, initializer labels, Swift 6 concurrency, SwiftUI overloads) and hand-trace new tests.
6. Ship through a PR; the automatic CI run is the build/test evidence. Do not also dispatch a manual run. Never claim a build or test passed without that run.

## Project conventions

- `Sources/Domain` is pure Foundation code, built both into the app target and as the `SlangenwisselDomain` Swift package for Swift Testing (`Tests/Domain`).
- `Sources/Persistence` holds SwiftData models and `LocalStore`. Fields added after a release must be Optional so SwiftData migrates lightweight; never remove or rename a shipped field.
- `Sources/UI` holds thin SwiftUI views and `Theme.swift`. Use brand colors (`Color.brandInk`, …) and `brandCard()`, not ad-hoc colors. See `docs/DESIGN.md`.
- Strings: Dutch first, English second, only in `scripts/localizations.py`. Use `Text(verbatim:)` for user data, `String(format: NSLocalizedString(…))` for formatted text, and `cond ? Text("a") : Text("b")` instead of `Text(cond ? "a" : "b")`.
- Simulator tests use an in-memory store via `SLANGENWISSEL_LOCAL_TESTS=1` (scheme TestAction and UI test launch environment), compiled only under `DEBUG && targetEnvironment(simulator)`.
- Use stable `accessibilityIdentifier`s for UI tests instead of localized labels.

## Troubleshooting CI

Use `gh run list/view/download --repo jeroenfurst/ios-slangensysteem-app`. Inspect `swift-test.log`, `swift-tests*.xml`, `xcodebuild-build.log` (compile), `xcodebuild.log` (tests), `destinations.log` and `ios.xcresult` from the `ios-results-*` artifact. Fix the first compiler diagnostic; do not disable strict concurrency, remove tests, use `continue-on-error` or raise timeouts to make CI green. See `docs/CI-CD.md`.

## Release boundary

`ios-release.yml` requires `IOS_RELEASE_ENABLED=true`, a manual dispatch from `main` and the typed confirmation `UPLOAD_TO_TESTFLIGHT`. Obtain explicit owner approval first. Check App Store Connect processing separately from upload acceptance.
