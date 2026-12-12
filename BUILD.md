# K Timeline · build and release

K Timeline targets iPhone, iOS 17 or later. The app and widget share offline Swift sources. The verification and upload jobs use GitHub's standard Apple Silicon `macos-15` hosted runner. No local Mac, signing files in the checkout or external compute credentials are needed for CI verification.

Use a dedicated public repository with `main` as the protected default branch. Review changes to workflows, the verification script and XcodeGen settings before merging. Upload only this repository's tracked files. Never copy a parent directory, a working key directory or an old Git history into this repository.

## 1. Validate before publishing

- Run `python3 verify_project.py` at the project root before the initial commit. Run `python3 verify_project.py --history` in a complete Git clone before every push. Both modes run offline and use only the Python standard library.
- The script checks common secret patterns, forbidden credential files, IPv4 strings, prohibited APIs, the app icon, project settings and unit test declarations. These checks cannot detect every secret. Inspect the staged diff and history, enable GitHub secret scanning and push protection, and stop if a suspicious value appears. Revoke compromised credentials before considering any history cleanup.
- XcodeGen creates both Info.plist files under `Generated/` and the Xcode project at build time. Version settings live in `project.yml`. The deployment target remains iOS 17. The selected Xcode 26.3 compiler uses Swift 5 language mode and complete strict concurrency checking.

## 2. Verify on GitHub Actions

A push to `main`, pull request, or manual run starts **K Timeline verification**. It has read-only repository access and no Apple credentials. Full history is checked before XcodeGen runs. Two independent XCTest results must pass on the same iPhone 17 Pro simulator with iOS 26.2. One runs the entire unit target with at least 100 passes. The other runs the entire UI target. Failures, skips, expected failures, or too few tests block release.

Attach screenshots as PNG data with names beginning `KT-` and lifetime `.keepAlways`. The collector exports XCUITest attachments, verifies at least 20 distinct PNG hashes, and records every named image, test count, commit, workflow attempt and toolchain version in `manifest.json`. Only the review set enters the public artifact. Use synthetic demonstration data. Never include credentials or personal data in screenshot fixtures or console output.

Download the complete `kt-review-<run id>-<attempt>` artifact and inspect **every** image at native resolution. Check each language and theme for clipped text, overlaps, missing controls, blank screens, and incorrect session boundaries. If an issue appears, fix the source and repeat the complete check. The artifact expires after seven days. Simulator evidence does not establish physical-device coverage.

## 3. Configure protected signing

Create the App Store Connect app record for `com.kzg.ktimeline` and register the separate widget identifier `com.kzg.ktimeline.widget`. Use an existing Apple Distribution identity when possible. Create two App Store distribution profiles for that same identity and the two distinct bundle IDs. The code does not create, revoke or overwrite account-wide signing assets.

Create a GitHub Actions environment named `testflight` restricted to protected `main`. Scope all the following secrets to that environment. Base64 values must be single-line encodings of the original files, entered through a trusted secret manager. Base64 itself does not encrypt data.

| Secret | Required value |
| --- | --- |
| `APPLE_TEAM_ID` | Apple Developer team identifier |
| `DISTRIBUTION_P12_B64` | Distribution certificate with matching private key, exported as encrypted PKCS#12 |
| `DISTRIBUTION_P12_PASSWORD` | Password protecting that PKCS#12 export |
| `APP_PROFILE_B64` | App Store distribution profile for the app |
| `WIDGET_PROFILE_B64` | App Store distribution profile for the widget |
| `ASC_APP_ID` | Numeric Apple ID of the app |
| `ASC_KEY_ID` | App Store Connect team API key identifier |
| `ASC_ISSUER_ID` | Team API issuer identifier |
| `ASC_PRIVATE_KEY_B64` | App Store Connect team API private key with permission to upload and inspect builds |

## 4. Send only the reviewed build to TestFlight

After all images pass visual review, dispatch **K Timeline TestFlight upload** from `main`. Supply the successful verification run ID and the SHA-256 of the reviewed `manifest.json`. Attest to the inspection only after checking all images. A reviewer with repository write access can dispatch the workflow using GitHub's UI or API. The attestation is a record of visual review, not automated proof of image quality.

The first job validates the verification workflow, commit SHA, latest attempt, successful main-branch conclusion, exact artifact contents and every digest. Pull request runs cannot authorize signing. The signing job compares toolchains, uses a temporary keychain, validates both profiles against the common identity, builds the archive, exports a private IPA and cleans up temporary signing material. Build numbers use the upload run number and attempt. Do not reset the release workflow counter for the same app version.

The upload step uses `ASC_BYPASS_KEYCHAIN=1` and `asc builds upload --wait`. It queries the exact iOS build number for Apple's `VALID` processing state. A failed wait or query can occur after Apple accepted the binary. Check that build in App Store Connect before retrying. Public summaries omit the IPA, credentials, raw Apple response and signing logs.

This workflow stops at App Store Connect processing. It does not enroll external testers, submit App Review, change the release policy or start a timer. Before a separate production submission, complete the privacy disclosure and metadata, confirm the required submission spacing, run `asc validate` with zero blocking issues and errors, and select `AFTER_APPROVAL`.
