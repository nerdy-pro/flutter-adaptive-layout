# flutter_adaptive_layout — Responsive & Adaptive Layouts for Flutter

[![Pub Version](https://img.shields.io/pub/v/flutter_adaptive_layout)](https://pub.dev/packages/flutter_adaptive_layout)
[![Pub Likes](https://img.shields.io/pub/likes/flutter_adaptive_layout)](https://pub.dev/packages/flutter_adaptive_layout)
[![Pub Points](https://img.shields.io/pub/points/flutter_adaptive_layout)](https://pub.dev/packages/flutter_adaptive_layout/score)
[![License](https://img.shields.io/github/license/nerdy-pro/flutter-adaptive-layout)](https://github.com/nerdy-pro/flutter-adaptive-layout/blob/main/LICENSE)

**flutter_adaptive_layout chooses a small, medium, or large layout for a Flutter widget.** Use `AdaptiveLayout` for the whole screen or [`AdaptiveLayout.container`](#sizing-a-panel-by-available-width) for a panel that can resize independently.

[Open the interactive web demo](https://nerdy-pro.github.io/flutter-adaptive-layout/) to see how the same gallery responds to resizing, rotation and custom breakpoints.

```dart
AdaptiveLayout(
  smallBuilder: (context, child) => child!,          // phone
  mediumBuilder: (context, child) => Center(child: child),  // tablet
  largeBuilder: (context, child) => Row(children: [const Sidebar(), Expanded(child: child!)]), // desktop
  child: const MyHomePage(),
)
```

## Table of contents

- [Why use it](#why-use-it)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Interactive web demo](#interactive-web-demo)
- [How screen size is decided](#how-screen-size-is-decided)
- [Sizing a panel by available width](#sizing-a-panel-by-available-width)
- [Animating layout changes](#animating-layout-changes)
- [Box layout requirements](#box-layout-requirements)
- [Changing the breakpoints](#changing-the-breakpoints)
- [Writing a custom qualifier](#writing-a-custom-qualifier)
- [API reference](#api-reference)
- [FAQ](#faq)
- [Gallery](#gallery)
- [Compatibility](#compatibility)

## Why use it

- **Independent layouts.** Give the page and each panel their own `smallBuilder`, `mediumBuilder`, and `largeBuilder`.
- **Breakpoints you control.** Defaults are 400 and 600 logical pixels. Override them per widget or for the whole app.
- **Share content across layouts.** Each builder receives the same `child` argument. [Preserve state across layout changes](#how-do-i-preserve-state-across-layout-changes) when the wrappers differ.
- **Pluggable sizing logic.** Implement `ScreenSizeQualifier` to classify screens however your design system does.
- **No extra dependencies.** Built with Flutter's `MediaQuery` and `LayoutBuilder` on iOS, Android, web, macOS, Windows, and Linux.

## Installation

Add the package with the Flutter CLI:

```shell
flutter pub add flutter_adaptive_layout
```

Or add it to `pubspec.yaml` directly:

```yaml
dependencies:
  flutter_adaptive_layout: ^2.1.3
```

Then import it:

```dart
import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';
```

## Quick start

Wrap the widget whose layout should adapt:

```dart
@override
Widget build(BuildContext context) {
  return AdaptiveLayout(
    smallBuilder: (context, child) => child!,
    mediumBuilder: (context, child) => Center(
      child: Material(
        color: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints.tight(const Size.square(400)),
          child: child,
        ),
      ),
    ),
    largeBuilder: (context, child) => Center(
      child: Material(
        color: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints.tight(const Size.square(600)),
          child: child,
        ),
      ),
    ),
    child: const MyHomePage(),
  );
}
```

Every builder is optional. If the builder for the current screen size is missing, `AdaptiveLayout` falls back to `child` — so you can style just the sizes you care about:

```dart
AdaptiveLayout(
  largeBuilder: (context, child) => Center(child: SizedBox(width: 600, child: child)),
  child: const ArticleView(), // used as-is on small and medium screens
)
```

Switching between small and medium keeps the same `ArticleView` in place. The category change alone won't rebuild it, even during a fade. If `ArticleView` reads the window size from `MediaQuery`, it still rebuilds when that size changes.

If neither a matching builder nor a `child` is provided, `AdaptiveLayout` throws an `UnimplementedError`.

A complete, runnable app lives in the [`/example`](https://github.com/nerdy-pro/flutter-adaptive-layout/tree/main/example) directory.

## Interactive web demo

In the [playground](https://nerdy-pro.github.io/flutter-adaptive-layout/), drag the preview's corner or move the sliders. The badge shows which builder `AdaptiveLayout` selected. Try **400** and **401** to switch from one column to two, then **600** and **601** to switch from two to three. The shortcuts follow your breakpoints.

Select **Reset** and **Rotate**. In **Screen** mode, the shortest side stays at 560 logical pixels and the gallery keeps two columns. Switch to **Container** and rotate again. The width grows from 560 to 880, so the gallery switches to three columns.

In either mode, set **Fade duration** to **500 ms** and switch between **400** and **401** to see the new layout fade in. Turn on **Reduce motion** to see the same changes instantly. The preview also respects your device's reduced-motion setting.

To run the [demo source](https://github.com/nerdy-pro/flutter-adaptive-layout/tree/main/example/lib/demo) locally, use Flutter 3.50.3 from the repository root. This version keeps the slider's accessible value in sync when you click **Reset**.

```sh
flutter pub get
cd example
flutter run -d chrome --target lib/demo/main.dart
```

## How screen size is decided

The default `BreakpointsQualifier` reads `MediaQuery.of(context).size.shortestSide` and compares it against two breakpoints:

| Screen size | Condition | Default range in logical pixels | Typical device |
|---|---|---|---|
| `ScreenSize.small` | `shortestSide <= smallBreakpoint` | Up to and including 400 | Phones |
| `ScreenSize.medium` | `smallBreakpoint < shortestSide <= mediumBreakpoint` | Above 400 through 600 | Small tablets |
| `ScreenSize.large` | `shortestSide > mediumBreakpoint` | Above 600 | Large tablets, desktop |

Two details worth knowing:

- The upper bound is inclusive. With the defaults, 400 selects small, 400.25 and 600 select medium, and 600.25 selects large.
- Using `shortestSide` rather than width is deliberate: **rotating a device does not change its screen size classification**, so a phone stays "small" in landscape instead of jumping to a tablet layout.

With the built-in qualifier, a keyboard inset change reruns the selected builder only if the builder subscribes to that change. To track the keyboard height, read `MediaQuery.of(context).viewInsets.bottom` inside the builder. Selecting another screen size or replacing the builder for the current size drops the previous builder’s subscriptions.

## Sizing a panel by available width

Use `AdaptiveLayout.container` when dragging a divider should change a panel's layout while the window stays the same size. Each panel uses `LayoutBuilder` to read the maximum width its parent allows (`BoxConstraints.maxWidth`) in logical pixels. A sidebar 320 logical pixels wide can use the small layout inside a large page.

The default boundaries are inclusive. Widths up to 400 select small, widths above 400 through 600 select medium, and wider panels select large. Height has no effect, even when it is unbounded in a vertical list.

If the panel's width and breakpoints change in the same frame, the layout uses the new values together. For example, a panel can grow from 500 to 700 logical pixels while its breakpoints change from 400 and 600 to 600 and 800. Both configurations select medium, so compatible content stays mounted and no fade starts.

This reading pane shows the article alone at widths up to 720 logical pixels. Wider panes add an outline alongside the article.

```dart
Widget readingPane(Widget article, Widget outline) {
  return AdaptiveLayout.container(
    mediumBreakpoint: 720,
    largeBuilder: (context, child) => Row(
      children: [
        SizedBox(width: 200, child: outline),
        Expanded(child: child!),
      ],
    ),
    child: article,
  );
}
```

**Unbounded width selects large.** In a horizontal scroll view, give the pane a finite width with `SizedBox(width: 800, child: readingPane(article, outline))`. The `Expanded` in this example needs that limit.

For panels inside a `Row`, `CustomScrollView` or `IntrinsicWidth`, see [Box layout requirements](#box-layout-requirements).

## Animating layout changes

Layouts switch instantly by default. Set a positive `transitionDuration` on `AdaptiveLayout` or `AdaptiveLayout.container` to fade in the newly selected layout. For example, this panel adds padding when its width passes 600 logical pixels.

```dart
Widget articlePanel(Widget article) {
  return AdaptiveLayout.container(
    transitionDuration: const Duration(milliseconds: 200),
    transitionCurve: Curves.easeInOut,
    largeBuilder: (context, child) => Padding(
      padding: const EdgeInsets.all(24),
      child: child,
    ),
    child: article,
  );
}
```

The first layout appears immediately. Enabling transitions later keeps the current layout fully visible. If the `ScreenSize` changes in that same frame, the new layout fades in.

Resizing within the same `ScreenSize` leaves a running fade alone. Crossing another breakpoint during a fade immediately selects the latest layout and restarts the fade. A builder selected by a custom qualifier and the `child` fallback follow the same rules.

During a fade, the incoming layout ignores new taps and clicks while it is fully transparent. Its controls respond as soon as it becomes visible, even before the fade finishes.

Only the selected layout is mounted. Compatible children keep their state, but adding or removing a wrapper such as `Padding` can recreate the child's `State`. To [preserve state across layout changes](#how-do-i-preserve-state-across-layout-changes), keep the data above the layout or give the shared child a stable `GlobalKey`. The [counter example](https://github.com/nerdy-pro/flutter-adaptive-layout/blob/main/example/lib/main.dart) uses a key so the count survives each fade.

The nearest `MediaQuery` controls reduced motion. When `MediaQueryData.disableAnimations` is true, the layout appears immediately and any running fade ends. When it is false, fades use the configured duration even if the platform requests reduced motion. Without a `MediaQuery`, the platform setting applies.

Setting `transitionDuration` to `Duration.zero` or disabling `TickerMode` always makes the current layout fully visible immediately.

## Box layout requirements

With the default `Duration.zero`, a screen-based `AdaptiveLayout` can pass an `Expanded` or a sliver through to a compatible parent. Switching to `AdaptiveLayout.container` adds a [`LayoutBuilder`](https://api.flutter.dev/flutter/widgets/LayoutBuilder-class.html). Setting a positive `transitionDuration` on either constructor adds a `FadeTransition` from the first build, even when reduced motion skips the fade.

Both wrappers require each builder and the fallback `child` to provide a box widget, such as `Padding` or `Row`. The examples below use the `articlePanel` defined above.

**Rows and columns.** Returning [`Expanded`](https://api.flutter.dev/flutter/widgets/Expanded-class.html) from a builder can cause an `Incorrect use of ParentDataWidget` error because flex parent data cannot pass through either wrapper. Put `Expanded` around the panel, directly under the outer `Row` or `Column`. In `readingPane`, the builder creates its own `Row`, so its `Expanded` belongs inside that row.

```dart
Widget articleRow(Widget article) {
  return Row(children: [Expanded(child: articlePanel(article))]);
}
```

**Slivers.** In `CustomScrollView.slivers`, wrap the panel in a [`SliverToBoxAdapter`](https://api.flutter.dev/flutter/widgets/SliverToBoxAdapter-class.html). Keep slivers such as `SliverList` outside the panel.

```dart
Widget articleScrollView(Widget article) {
  return CustomScrollView(
    slivers: [SliverToBoxAdapter(child: articlePanel(article))],
  );
}
```

**Intrinsic width.** The container's `LayoutBuilder` cannot report intrinsic dimensions. A fixed-width `SizedBox` between [`IntrinsicWidth`](https://api.flutter.dev/flutter/widgets/IntrinsicWidth-class.html) and the panel answers the width request.

```dart
Widget fixedWidthArticle(Widget article) {
  return IntrinsicWidth(
    child: SizedBox(width: 500, child: articlePanel(article)),
  );
}
```

## Changing the breakpoints

### Per widget

For a panel, pass `smallBreakpoint` or `mediumBreakpoint` directly to [`AdaptiveLayout.container`](#sizing-a-panel-by-available-width). For screen sizing, pass a configured `BreakpointsQualifier` to `AdaptiveLayout`.

```dart
AdaptiveLayout(
  qualifier: const BreakpointsQualifier(
    smallBreakpoint: 300,
    mediumBreakpoint: 700,
  ),
  smallBuilder: ...,
  mediumBuilder: ...,
  largeBuilder: ...,
  child: ...,
)
```

### For the whole app

Wrap your widget tree in `BreakpointsSetting` to set the thresholds for both screen and container layouts.

```dart
BreakpointsSetting(
  smallScreenBreakpoint: 200,
  mediumScreenBreakpoint: 500,
  child: MaterialApp(...),
)
```

### Which value wins

Each breakpoint uses the first available value in this order.

1. The value passed to `BreakpointsQualifier` or directly to `AdaptiveLayout.container`
2. The nearest ancestor `BreakpointsSetting`
3. The built-in defaults — `400` and `600`

When you supply both breakpoints, the layout skips the `BreakpointsSetting` lookup. If you supply only `smallBreakpoint`, the layout still tracks changes to the inherited medium breakpoint.

Switching from inherited to explicit values takes effect immediately. Flutter can keep notifying a widget that previously read `BreakpointsSetting` until its element is deactivated.

### Valid breakpoints and upgrading from 1.x

Since 2.0.0, `BreakpointsQualifier` validates the resolved pair. The same rules apply to `AdaptiveLayout.container`. Both values must be finite and satisfy `0 <= smallBreakpoint <= mediumBreakpoint`. Invalid pairs throw `ArgumentError` in debug and release builds. The error reports both resolved values.

For example, setting only `smallBreakpoint: 800` conflicts with the default medium threshold of 600. Set `mediumBreakpoint` to at least 800 as well, or inherit a suitable value from `BreakpointsSetting`.

- **Skip medium** by setting both thresholds to the same value. With 800 and 800, a shortest side of 800 selects small and 800.25 selects large. This preserves the behavior of the old reversed pair 800 and 600.
- **Skip small** on positive surfaces by setting `smallBreakpoint` to zero.
- **Skip large** with a [custom qualifier](#writing-a-custom-qualifier) that returns only small or medium. Replace any use of `double.infinity` for this purpose.

## Writing a custom qualifier

To classify by window width, platform, or hinge state, implement `ScreenSizeQualifier` and pass it to the default `AdaptiveLayout` constructor.

```dart
class WidthQualifier extends ScreenSizeQualifier {
  @override
  ScreenSize qualify(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 600) return ScreenSize.small;
    if (width < 1024) return ScreenSize.medium;
    return ScreenSize.large;
  }
}

AdaptiveLayout(
  qualifier: WidthQualifier(),
  smallBuilder: ...,
  child: ...,
)
```

A custom qualifier runs whenever `AdaptiveLayout` builds. Read inherited values through the supplied context to subscribe to changes, and keep `qualify` free of side effects. Replacing the qualifier drops its subscriptions, even when the new instance has the same type.

If a parent rebuilds frequently, reuse builders and qualifiers that read inherited values when their behavior stays the same. Replacing one can move the rendered subtree to a new context.

## API reference

| Type                      | Description                                                                                       |
|---------------------------|---------------------------------------------------------------------------------------------------|
| `AdaptiveLayout`          | Stateless widget that chooses a layout by screen size or, with `AdaptiveLayout.container`, by available width. |
| `AdaptiveBuilder`         | `Widget Function(BuildContext context, Widget? child)` — the signature of each builder.              |
| `ScreenSize`              | Enum: `small`, `medium`, `large`.                                                                   |
| `ScreenSizeQualifier`     | Abstract class with a single `ScreenSize qualify(BuildContext context)` method. The extension point. |
| `BreakpointsQualifier`    | Default qualifier. Applies `smallBreakpoint` / `mediumBreakpoint` to `MediaQuery` shortest side.     |
| `BreakpointsSetting`      | `InheritedWidget` that overrides the default breakpoints for its subtree.                            |

### `AdaptiveLayout` parameters

| Parameter       | Type                    | Description                                                        |
|-----------------|-------------------------|--------------------------------------------------------------------|
| `child`         | `Widget?`               | Passed to the matching builder or used as the fallback.                     |
| `smallBuilder`  | `AdaptiveBuilder?`      | Layout for `ScreenSize.small`.                                       |
| `mediumBuilder` | `AdaptiveBuilder?`      | Layout for `ScreenSize.medium`.                                      |
| `largeBuilder`  | `AdaptiveBuilder?`      | Layout for `ScreenSize.large`.                                       |
| `transitionDuration` | `Duration`          | Fade duration on a category change. Defaults to `Duration.zero` (instant). |
| `transitionCurve` | `Curve`                | Opacity curve for the fade. Defaults to `Curves.easeOut`. |
| `qualifier`     | `ScreenSizeQualifier?`  | Only on `AdaptiveLayout()`. Defaults to `BreakpointsQualifier()`.      |
| `smallBreakpoint` | `num?`                | Only on `AdaptiveLayout.container()`. Inclusive upper width for small. |
| `mediumBreakpoint` | `num?`               | Only on `AdaptiveLayout.container()`. Inclusive upper width for medium. |

## FAQ

### How do I make a Flutter layout respond to screen size?

Wrap the widget in `AdaptiveLayout` and provide `smallBuilder`, `mediumBuilder`, and `largeBuilder`. The package reads the device size from `MediaQuery`, maps it to a `ScreenSize`, and builds only the matching variant.

### How do I change the default breakpoints?

Set `smallBreakpoint` and `mediumBreakpoint` on `BreakpointsQualifier` for a screen or on `AdaptiveLayout.container` for a panel. Wrap your app in `BreakpointsSetting` to change the defaults for both.

### How do I preserve state across layout changes?

If one builder returns `child` directly and another wraps it in `Center`, Flutter can recreate the child's `State` when the window crosses a breakpoint. Even a `const` child can lose its local state.

For a form, keep the input data or controllers in a parent above `AdaptiveLayout`. To move an entire stateful subtree between layouts in the same frame, create a `final` key such as `final _pageKey = GlobalKey();` on the parent’s `State`, outside `build`. Pass `MyHomePage(key: _pageKey)` as the child and include it exactly once in each layout. The [counter example](https://github.com/nerdy-pro/flutter-adaptive-layout/blob/main/example/lib/main.dart) uses this approach.

### Does the layout change when the device rotates?

The default `AdaptiveLayout` uses `MediaQuery.of(context).size.shortestSide`, which stays the same when width and height swap. `AdaptiveLayout.container` can switch layouts if rotation changes the width available to the panel.

### What is the difference between this and `LayoutBuilder`?

`LayoutBuilder` gives you the parent's constraints. `AdaptiveLayout.container` uses it to select a builder by available width and handles breakpoints and the `child` fallback for you. Use `LayoutBuilder` directly for rules that need the full constraints, such as an aspect ratio. The default `AdaptiveLayout` measures the window via `MediaQuery` even inside a narrow panel.

### Do I have to provide all three builders?

No. Both constructors use `child` when the selected builder is missing. If you provide only `largeBuilder`, for example, small and medium layouts show `child`. If `child` is also missing, the widget throws `UnimplementedError`.

### Does it work on web and desktop?

Yes. The default layout follows the window size. Container layouts follow the space each parent gives them.

## Gallery

The example app rendered at three screen sizes:

| iPhone 14 (small) | iPad Mini (medium) | iPad Pro 12.9" (large) |
|---|---|---|
| ![flutter_adaptive_layout small screen layout on iPhone 14](https://raw.githubusercontent.com/nerdy-pro/flutter-adaptive-layout/v2.1.3/img/iphone_14.png) | ![flutter_adaptive_layout medium screen layout on iPad Mini](https://raw.githubusercontent.com/nerdy-pro/flutter-adaptive-layout/v2.1.3/img/ipad_mini.png) | ![flutter_adaptive_layout large screen layout on iPad Pro 12.9 inch](https://raw.githubusercontent.com/nerdy-pro/flutter-adaptive-layout/v2.1.3/img/ipad_12_inch.png) |

## Compatibility

| Requirement | Version              |
|-------------|----------------------|
| Dart SDK    | `>=2.18.5 <4.0.0`    |
| Flutter     | `>=3.3.9`            |
| Platforms   | iOS, Android, web, macOS, Windows, Linux |

Flutter 3.3.9 is the first stable release that includes Dart 2.18.5. The previous Flutter minimum of 1.17.0 could never satisfy the package’s Dart requirement.

## Contributing

Issues and pull requests are welcome on [GitHub](https://github.com/nerdy-pro/flutter-adaptive-layout). See [CHANGELOG.md](https://github.com/nerdy-pro/flutter-adaptive-layout/blob/main/CHANGELOG.md) for the release history.

### Checking package test coverage

On pull requests to `main`, open the **CI** run summary to see line coverage and missed line numbers for each library file. The **package-coverage** artifact contains `lcov.info` and is available for seven days. There is no minimum coverage percentage.

To reproduce the report, run these commands from the repository root with Flutter 3.44.9.

```sh
flutter pub get
flutter test --coverage --coverage-path build/coverage/raw.info
dart tool/coverage.dart
```

The script prints the same summary and writes `build/coverage/lcov.info`. It counts only lines Flutter reports in the root `lib/`. The example suite runs separately.

The [coverage script](https://github.com/nerdy-pro/flutter-adaptive-layout/blob/main/tool/coverage.dart) skips `generated/` directories, files with the standard Dart generated-code header and files ending in `.g.dart`, `.gen.dart`, `.gr.dart`, `.freezed.dart`, `.mocks.dart` or `.generated.dart`.

### Benchmarking layout rebuilds

The [layout benchmark](https://github.com/nerdy-pro/flutter-adaptive-layout/tree/main/example/benchmark) measures builder calls and Flutter frame timings during resizes, category changes and keyboard inset updates. Run `./example/benchmark/run_macos.sh` from the repository root on macOS to compare your checkout with the recorded baseline. The example's widget tests check the same scenarios on every pull request.

### Checking the minimum Flutter version

The **Minimum Flutter SDK** job runs on pull requests to `main`. It reads `environment.flutter` from the root `pubspec.yaml`, tests container updates and builds the example against the local package. To reproduce the check on Linux, select the minimum Flutter SDK and run these commands from the repository root.

```sh
flutter pub get
flutter analyze --no-pub lib test/adaptive_layout_container_test.dart
flutter test --no-pub test/adaptive_layout_container_test.dart
cd example
flutter analyze --no-pub lib
flutter build bundle --debug --no-pub
```

To raise the minimum, set `environment.flutter` to `">=X.Y.Z"` using a stable Flutter release and update the compatibility table above. CI picks up the new version automatically. If the constraint format changes, update the version check in `.github/workflows/ci.yml` too.

The other package tests use newer Flutter test APIs. Keep the container update tests compatible with the minimum SDK.

### Checking the latest stable Flutter SDK

The **Latest stable Flutter SDK** job runs on pull requests to `main`. It follows the stable channel to catch new deprecations and test failures. To reproduce a run, select the [Flutter release](https://docs.flutter.dev/install/archive) listed in **Show Flutter and Dart versions**.

Run these commands from the repository root. Some Flutter versions update both `analysis_options.yaml` files during `flutter pub get`. A separate checkout isolates those edits.

```sh
flutter --version
dart --version
flutter pub get
flutter analyze --no-pub lib test tool
flutter test --no-pub test/adaptive_layout_test.dart test/adaptive_layout_container_test.dart test/adaptive_layout_transition_test.dart
flutter test --no-pub tool/coverage_test.dart
cd example
flutter analyze --no-pub lib test benchmark
flutter test --no-pub
```

The **Analyze & test** job still runs the full package suite and collects coverage on Flutter 3.44.9. Only that job compares golden images on pull requests. Change the pin only when regenerating the goldens.

### Verifying a published release

After a successful upload, **Publish** waits for the tagged version to appear in the pub.dev index. It checks the archive's SHA-256 against the registry and compares the manifest, library, README, changelog, license and gallery images with the tag. It then installs that exact version in a temporary copy of the example with a fresh package cache and runs analysis and tests.

If verification fails after upload, the package is already published. To retry just the checks, run [Verify pub.dev release](https://github.com/nerdy-pro/flutter-adaptive-layout/actions/workflows/verify.yml) from `main` with the original tag. This GitHub CLI command checks 2.1.1.

```sh
gh workflow run verify.yml --ref main -f tag=v2.1.1
```

To run the same checks locally, use Flutter 3.44.9, Bash, Git, curl, jq, [yq](https://github.com/mikefarah/yq) and shasum. From the repository root with the release tag fetched, run `.github/scripts/verify-release.sh v2.1.1`.

## License

MIT © [Nerdy Pro](https://nerdy.pro). See [LICENSE](https://github.com/nerdy-pro/flutter-adaptive-layout/blob/main/LICENSE).

## About

`flutter_adaptive_layout` is built and maintained by **[Nerdy Pro](https://nerdy.pro)** — a mobile and Flutter development studio. Visit [nerdy.pro](https://nerdy.pro) to see what else we build, or find more of our open source work on [GitHub](https://github.com/nerdy-pro).
