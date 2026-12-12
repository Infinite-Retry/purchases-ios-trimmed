# AWE trimmed fork

Branch `awe-trim` starts at 5.105.0 (351a5a8d3), the commit purchases-kmp 4.3.0 bundles and AWE ships.
The goal is to delete everything AWE doesn't call, measuring each cut.

- `awe/measure_size.sh` links `awe/SizeProbe` with `-dead_strip -ObjC`, as the app does, and prints segment sizes
  and a breakdown by `Sources/` directory.
- `awe/SizeProbe/Sources/SizeProbe/main.swift` is the list of SDK calls AWE makes. Keep it in step with AWE's
  `IapManager.kt` and `RevenuecatInitializer.kt`.

Baseline, untouched 5.105.0: `__TEXT` 6.65 MB, `__DATA_CONST` 0.28 MB, `__DATA` 0.69 MB, stripped binary 8.30 MB.
