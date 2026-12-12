# K Timeline · iPhone 1.0.0

| Field | Value |
| --- | --- |
| Product name | K Timeline 全球市场时钟 |
| Primary locale | Simplified Chinese |
| SKU | KZG-KTL-IOS-001 |
| App | com.kzg.ktimeline |
| Extension | com.kzg.ktimeline.widget |
| Distribution | TestFlight upload first, automatic release only after separate App Review approval |

The display names and SKU are proposals pending App Store Connect availability. Only the app needs an App Store record. Both targets require a registered identifier and distribution profile.

[Apple identifiers](https://developer.apple.com/account/resources/identifiers/list) · [New app record](https://appstoreconnect.apple.com/apps) · [Restricted signing environment](https://github.com/Kzggzk/KTimeline-iOS/settings/environments/30500863957/edit)

The bilingual listing is in [metadata.json](metadata.json). The app uses no tracking SDKs or account system. Confirm that the final binary and any later changes still match the [privacy disclosure](https://github.com/Kzggzk/KTimeline-iOS/blob/main/PRIVACY.md) before publishing App Privacy. Enter the account holder's review contact privately in App Store Connect.

Simulator captures are QA evidence for a fixed preview date. They do not establish device testing or App Store approval. Confirm the target App Store screenshot display sizes separately before submission.

## Provisioning assistant

The optional Python 3.12 helper runs in the isolated ktimeline directory on an authenticated release host. It reads no other projects, stores no key files and never deletes certificates or changes services. It requires `asc` with explicit access to the intended Apple team, `gh` with environment secret access, OpenSSL and the six base secrets listed in `prepare.py`. The team identifier and certificate resource ID must correspond to the .p12 identity already injected via the protected environment. Run the helper without `--apply` for a read-only check. With `--apply` it can register the two explicitly scoped identifiers and prepare their matching App Store profiles, preserving existing secrets and stopping on mismatches. It can bind the numeric app ID after creation. This branch is for release preparation only. Run the upload workflow on the verified main commit.

This process still requires real account authorization. No sample credential, certificate export or API response belongs in Git.
