# AWE trimmed fork

Branch `awe-trim` is purchases-ios 5.114.0 with everything AWE doesn't call deleted, each cut measured. It started
at 5.105.0 (351a5a8d3), the commit purchases-kmp 4.3.0 bundles, and takes later releases by merging the upstream
tag (see "Taking an upstream release").

- `awe/measure_size.sh` links `awe/SizeProbe` with `-dead_strip -ObjC`, as the app does, and prints segment sizes
  and a breakdown by `Sources/` directory.
- `awe/SizeProbe/Sources/SizeProbe/main.swift` is the list of SDK calls AWE makes. Keep it in step with AWE's
  `IapManager.kt` and `RevenuecatInitializer.kt`.

Baseline, untouched 5.105.0: `__TEXT` 6.65 MB, `__DATA_CONST` 0.28 MB, `__DATA` 0.69 MB, stripped binary 8.30 MB.

## Cuts so far

| Cut | Stripped probe |
| --- | --- |
| Untouched 5.105.0 | 8.30 MB |
| Paywalls, ads, web purchase redemption, customer center, events | 4.34 MB |
| Diagnostics (hooks kept as no-ops) | 4.22 MB |
| StoreKit 1, receipt fetching and local receipt parsing | 3.88 MB |
| Virtual currencies, remote config, API source failover, health checks, web billing, Test Store | 3.35 MB |
| Obsoletions, deprecated API, StoreKit 1 wrappers, debug and verbose logging | 3.13 MB |
| `StoreKitVersion` and the branches on it | 3.13 MB |
| Merge of 5.109.0, without multiseat and the new checkpoint, workflow, ads and paywall asset code | 3.18 MB |
| Merge of 5.110.0, without its multiseat sheet and checkpoint fallback code | 3.18 MB |
| Merge of 5.112.0, without its multiseat consent sheet and eligibility check | 3.18 MB |
| Ad and attribution APIs, the AdServices token and ATT consent status | 3.10 MB |
| Merge of 5.114.0, without its SwiftUI multiseat consent sheet and ATT status read | 3.10 MB |

The 5.109.0 merge grew the probe by 55 KB: DPoP request signing for IAM tokens and pre-emptive token refresh, both
inside `TokenManager`, which every request passes through even though AWE never enables IAM.

What the fork no longer does:

- Requires StoreKit 2. `StoreKitVersion` and every `storeKitVersion:` parameter are gone, `with(storeKit1Timeout:)`
  is `with(storeKitTimeout:)`, and requests always send `X-StoreKit2-Enabled: true` and `X-StoreKit-Version: 2`.
- No receipt file: nothing reads, refreshes or parses the App Store receipt. Posts carry the StoreKit 2 JWS.
- Intro eligibility comes from StoreKit 2 only, with no backend or receipt fallback.
- macOS sandbox detection no longer reads the receipt's environment.
- Offerings don't wait on remote config, paywall assets aren't warmed up, and no events or diagnostics are sent.
- No virtual currencies, Web Billing, Test Store (`test_` API keys are rejected with an error log) or SDK health
  check (`PurchasesDiagnostics`).
- No remote config, so the API host can't be moved remotely (the built-in fallback hosts still apply) and remote SDK
  settings are gone: an external purchase stops as not eligible instead of consulting a storefront allowlist.
- Deprecated and obsoleted API is deleted, along with `sk1Product`, `sk1Transaction` and `sk1Discount`.
- Promoted purchases arrive only through StoreKit 2 purchase intents (iOS 16.4+).
- No multiseat subscriptions: no `with(seats:)`, tiered seat pricing or invitation sheets.
- Nothing logs at debug or verbose. Tests that watched those lines to observe in-flight request sharing are deleted.
- No ad or attribution APIs: no AdServices token, `addAttributionData`, attribution, analytics or messaging network
  ID setters (`setAdjustID`, `setAppsflyerID`, `setMixpanelDistinctID`, ...), install attribution setters
  (`setMediaSource`, `setCampaign`, ...), AppsFlyer or Appstack conversion data, or `collectDeviceIdentifiers()`.
  Nothing looks up `ASIdentifierManager` or `ATTrackingManager`, receipt posts carry no `$attConsentStatus`, and
  AdServices.framework isn't linked. Subscriber attributes remain for `setAttributes`, email, phone number, display
  name and push token, and receipt posts leave out `attributes` when none are unsynced.
- `DeviceIdentifierCollectionMode` keeps its three cases: `.automatic` now behaves like `.functional` (only the
  `X-Apple-Device-Identifier` header), and `.manualOnly` sends no device identifier at all.
- `switchUser(to:)` is public in every build, not only custom entitlements computation. It changes the app user ID on
  the device with no login request and no aliasing, clears the old ID's cached customer info and offerings, and
  refetches offerings.

## Working on it

- `awe/check.sh` compiles the core for macOS and prints the distinct errors.
- `awe/prune_xcodeproj.py` drops project references to files that upstream 5.114.0 has and the fork deleted. If a
  deleted file is restored, check out `project.pbxproj` from `HEAD` first and run it again.
- Tests: the `UnitTests` bundle is in the `CI-RevenueCat` plan; `StoreKitUnitTests` needs
  `-testPlan CI-AllTests -only-testing:StoreKitUnitTests`.

## Taking an upstream release

1. `git merge --no-ff <tag>`. Keep deleted files deleted, keep the fork's shape in content conflicts and apply
   upstream's change on top, and delete new files of removed or unneeded features.
2. Take upstream's `project.pbxproj`, set the tag in `awe/prune_xcodeproj.py` and run it. It leaves folder
   references and emptied groups, which go by hand.
3. Auto-merged files still bring in pieces of removed features (parameters, protocol members, strings, mocks):
   diff `Sources` against the previous fork commit and cut them, along with new debug and verbose logging.
4. Set the version in `awe/vendor.sh`, mirror any `Package.swift` change the vendored manifest needs, and measure.
