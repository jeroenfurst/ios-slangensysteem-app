# CI/CD

Same foundation as FamilyFlow (`jeroenfurst/ios-family-tasks-and-rewards-app`): a cheap Linux gate, one macOS simulator job, and a dormant manual TestFlight workflow. Standard library Python, no Fastlane or XcodeGen.

## Public repository and costs

The repository is meant to be **public**: GitHub Actions on standard GitHub-hosted runners (`ubuntu-24.04`, `macos-26-intel`) is free for public repositories. Larger runners and self-hosted runners are not used; larger runners are billed even for public repositories. While the repository is still private, every macOS minute counts against the personal allowance (about $0.062/minute).

Changing visibility is the owner's decision (Settings → General → Danger Zone → Change visibility). Before making it public:

- Check the history for secrets, a real team ID or bundle ID, and personal data. `Config/Local.xcconfig` is ignored; signing material never enters Git.
- Settings → Actions → General: require approval for workflows from outside contributors (fork PRs). The CI jobs are guarded by `github.repository == 'jeroenfurst/ios-slangensysteem-app'`, PR jobs get no secrets, and `pull_request_target` is never used.
- Restrict who can change `.github/workflows` and merge to `main`.

## Flow

| Stage | Runner | Behavior |
| --- | --- | --- |
| CI preflight | `ubuntu-24.04` | Runs the CI helper unit tests, computes the PR/push diff, finds the project and shared scheme from `.github/ios-ci.json`. Docs-only and draft PRs stop here. 5-minute timeout. |
| iOS simulator | `macos-26-intel` | Pinned Xcode 26.6. Structure check, `swift test` for `SlangenwisselDomain`, then `build-for-testing` while the newest eligible installed iPhone simulator boots (first boot on Intel runs a ~3 minute data migration), then `test-without-building` (integration + UI tests), unsigned. 25-minute timeout. |
| Results | same job | `ios-results-<run>-<attempt>` artifact: logs, Swift JUnit XML, `.xcresult`, failure attachments/screenshot. 3-day retention. |
| TestFlight | `macos-26-intel` | Manual dispatch from `main` only, with `IOS_RELEASE_ENABLED=true` and the confirmation `UPLOAD_TO_TESTFLIGHT`. 30-minute timeout. |

Triggers: pushes to `main`, PRs to `main` (opened, synchronize, reopened, ready for review) and manual dispatch. Obsolete runs on the same PR are cancelled. Recommended required checks: `CI preflight` and `iOS simulator`.

Simulator tests need no Apple account or signing (`CODE_SIGNING_ALLOWED=NO`). The shared scheme's TestAction sets `SLANGENWISSEL_LOCAL_TESTS=1` (with `shouldUseLaunchSchemeArgsEnv=NO`, otherwise Xcode ignores it) and the UI test sets it in its launch environment, so every test starts with an empty in-memory store.

Actions are pinned to full commit SHAs: checkout v4.3.1 (`34e114876b0b11c390a56381ad16ebd13914f8d5`), upload-artifact v4.6.2 (`ea165f8d65b6e75b540449e92b4886f43607fa02`). The previous workflows used the `xcode-27` runner label; that is not a standard hosted label and was replaced by the pairing that FamilyFlow verified.

## Troubleshooting from Windows

```powershell
gh run list --repo jeroenfurst/ios-slangensysteem-app --limit 5
gh run view <run-id> --repo jeroenfurst/ios-slangensysteem-app --log-failed
gh run download <run-id> --repo jeroenfurst/ios-slangensysteem-app
```

Fix the first compiler error. No eligible simulator means the runner image changed: update the runner and Xcode pin together, with evidence from the [runner image inventory](https://github.com/actions/runner-images/blob/main/images/macos/macos-26-Readme.md).

## TestFlight setup (later)

Requires a paid Apple Developer Program membership, an App Store Connect app record and an App Store distribution certificate and profile for your own bundle ID. Settings → Secrets and variables → Actions:

| Type | Name | Purpose |
| --- | --- | --- |
| Variable | `APPLE_TEAM_ID` | Personal developer team ID |
| Variable | `APP_BUNDLE_IDENTIFIER` | Registered app ID (not `com.example.*`) |
| Variable | `IOS_RELEASE_ENABLED` | `true` only after explicit approval |
| Secret | `APPLE_DISTRIBUTION_P12_BASE64` | Base64 distribution certificate including private key |
| Secret | `APPLE_DISTRIBUTION_P12_PASSWORD` | Password of that P12 |
| Secret | `APPLE_PROVISIONING_PROFILE_BASE64` | Base64 App Store provisioning profile |
| Secret | `ASC_PRIVATE_KEY_BASE64` | Base64 App Store Connect API `.p8` key |
| Secret | `ASC_KEY_ID` | API key ID |
| Secret | `ASC_ISSUER_ID` | API issuer ID |

Repository secrets are not exposed to fork PRs, also in a public repository. `scripts/ci/release.py` checks the profile against team and bundle, imports Apple's WWDR G3 intermediate (pinned SHA-256), archives with a temporary Info.plist whose build number is `run_number.run_attempt`, exports, validates and uploads with `altool`, and always cleans up the keychain and profile. The app has no entitlements (no iCloud or push), so the profile needs no capabilities.
