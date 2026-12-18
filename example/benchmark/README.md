# Layout rebuild benchmark

This benchmark measures how often `AdaptiveLayout` calls a builder and how long Flutter takes to render each update. It exercises both screen and container layouts with the local package.

## Reproduce the baseline

Use a Git checkout on macOS with Flutter 3.44.9 on your `PATH` and Xcode set up for Flutter. Run these commands from the repository root.

```sh
flutter --version
(
  set -e
  mkdir -p build/benchmarks
  for run in 1 2 3; do
    ./example/benchmark/run_macos.sh > "build/benchmarks/layout-$run.csv"
  done
)
```

Each invocation builds `benchmark/main.dart` in profile mode and opens a window that closes automatically. Leave the window visible at its original size and avoid other heavy workloads. The script writes CSV to standard output and build logs and display details to standard error. It uses a temporary copy of the working files so Flutter's Xcode migrations and the macOS 12 deployment target required by Xcode 27 stay local to the build.

To check input sizes, category selection, call counts and widget reuse on any Flutter development host, run the example tests. These checks use no timing thresholds.

```sh
flutter pub get
cd example
flutter analyze --no-pub benchmark test
flutter test --no-pub test/benchmark_test.dart
```

## What changes on each frame

Each scenario mounts a fresh layout, then reuses that widget and its callbacks. All dimensions below are logical pixels. A `FittedBox` keeps the inner constraints consistent across host window sizes.

- **Resize** alternates between widths 500 and 550. Both select medium.
- **Switch** alternates between 500 and 650, crossing the inclusive medium boundary of 600 on every update.
- **Insets** alternates `MediaQueryData.viewInsets.bottom` between 0 and 240 at width 500. The plain builders ignore it. `insetBuilder` reads it to change color. The custom qualifier reads it to switch between medium and small.

When resizing the screen, the benchmark changes the synthetic `MediaQuery` size and layout width together. When resizing a container, it changes only the panel width inside a fixed 800 × 900 view. Height stays at 900. These inputs simulate a resize or keyboard change without moving the native window or launching a keyboard.

## Baseline

Measured on 2026-12-18 with the package at `777ddce` (2.1.0 in development), Flutter 3.44.9 (`6b182d2c75`), Dart 3.12.2 and Xcode 27.3. The host was an Apple M3 Max (`Mac15,9`, arm64) running macOS 27.0.1. The window was 1600 × 1200 physical pixels at a pixel ratio of 2 and 60 Hz.

Each run excludes the initial mount and 30 warmup updates per scenario. The next 120 updates each drive one frame. The runner matches engine `FrameTiming` reports by frame number because raster reports can arrive in batches. Missing samples fail the run.

Counts are per 120 updates. The qualifier column counts calls to the custom `qualify` method. Timings are **p50 / p95 in microseconds**. Each run uses nearest-rank percentiles. The table reports the median of each percentile across three runs.

| Scenario | Builder calls | Custom qualifier calls | Build (µs) | Raster (µs) | Total (µs) |
|---|---:|---:|---:|---:|---:|
| `screenResize` | 120 | 0 | 90 / 119 | 257 / 307 | 974 / 1057 |
| `screenSwitch` | 120 | 0 | 102 / 133 | 271 / 326 | 1005 / 1094 |
| `screenInsets` | 0 | 0 | 69 / 101 | 281 / 330 | 984 / 1085 |
| `insetBuilder` | 120 | 0 | 94 / 128 | 303 / 345 | 1033 / 1148 |
| `customQualifier` | 120 | 120 | 103 / 141 | 290 / 347 | 1030 / 1138 |
| `containerResize` | 120 | 0 | 95 / 132 | 294 / 335 | 1026 / 1190 |
| `containerSwitch` | 120 | 0 | 102 / 144 | 290 / 345 | 1027 / 1137 |
| `containerInsets` | 0 | 0 | 67 / 92 | 280 / 323 | 984 / 1053 |

The plain screen and container layouts made zero builder calls during inset-only updates. Reading the inset in the builder or in the custom qualifier triggered one builder call per update. Both kinds of resize also triggered one call per update, even within the medium category.

Counts were identical across all three runs. Timings varied more. For example, the container switch p95 total ranged from 1,108 to 1,771 µs.

Build and raster use `FrameTiming.buildDuration` and `rasterDuration`. Total uses `totalSpan` from vsync to raster finish, including scheduling delays. These measurements cover the full Flutter frame, including the harness and solid-color output. Compare timings on the same host and SDK under similar load.
