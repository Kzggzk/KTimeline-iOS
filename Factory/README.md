# Apple connection check

Run `node --test Factory/apple.test.mjs` for the offline contract tests. They generate a disposable key pair in memory and use simulated Apple responses. The tests do not access an Apple account.

After the workflow lands on main, use **Actions → Apple connection check → Run workflow** on main. Keep testflight limited to main. The only Apple request is a filtered GET to the apps endpoint, using a short-lived team JWT. There is no upload, account change, or approval bypass. The separate signing step checks presence only. It does not prove certificate validity or permission to submit.

| Result | Next step |
| --- | --- |
| API_CONFIGURATION_MISSING or INVALID | Check ASC_KEY_ID, ASC_ISSUER_ID and the single-line base64 of the original team key in ASC_PRIVATE_KEY_B64. Use environment secrets only. |
| API_AUTH_REJECTED | Check issuer and key pairing, revocation status and runner time. Do not rotate keys blindly. |
| API_PERMISSION_DENIED | Verify team API access, role and agreements in App Store Connect. |
| API_OK_RECORD_NOT_VISIBLE | Check the team and exact bundle identifier before creating any app record. |
| API_OK_APP_ID_MISSING or MISMATCH | Verify the numeric Apple ID for this record and set ASC_APP_ID in testflight. |
| API_OK_RECORD_MATCH | API read access and app mapping confirmed. Continue with the separate build and review gates in [BUILD.md](../BUILD.md). |
| APPLE_RATE_LIMIT or CONNECTION_FAILED | Wait for recovery before retrying. Check the runner connection and Apple service status. |

For another product, copy the Factory directory and the apple-check workflow into its own trusted repository. Set shortName in app.json to the lowercase suffix of com.kzg and widget to the actual extension choice. Configure its own protected environment. This changes the check target only. Build targets, signing profiles, store metadata and release evidence must correspond to that app. Do not copy private files between repositories.

[Apple access](https://appstoreconnect.apple.com/access/integrations/api) · [JWT format](https://developer.apple.com/documentation/appstoreconnectapi/generating-tokens-for-api-requests)
