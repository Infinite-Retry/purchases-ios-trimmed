# AWE trimmed fork

Branch `awe-trim` starts at 5.105.0 (351a5a8d3), the commit purchases-kmp 4.3.0 bundles and AWE ships.
The goal is to delete everything AWE doesn't call, measuring each cut.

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

What the fork no longer does:

- Requires StoreKit 2 (iOS 16+). `storeKitVersion: .storeKit1` is accepted and ignored.
- No receipt file: nothing reads, refreshes or parses the App Store receipt. Posts carry the StoreKit 2 JWS.
- Intro eligibility comes from StoreKit 2 only, with no backend or receipt fallback.
- macOS sandbox detection no longer reads the receipt's environment.
- Offerings don't wait on remote config, paywall assets aren't warmed up, and no events or diagnostics are sent.

## Working on it

- `awe/check.sh` compiles the core for macOS and prints the distinct errors.
- `awe/prune_xcodeproj.py` drops project references to files deleted since 351a5a8d3. If a deleted file is
  restored, check out `project.pbxproj` from `HEAD` first and run it again.
- Tests: the `UnitTests` bundle is in the `CI-RevenueCat` plan; `StoreKitUnitTests` needs
  `-testPlan CI-AllTests -only-testing:StoreKitUnitTests`.
