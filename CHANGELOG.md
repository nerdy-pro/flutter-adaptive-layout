## 2.1.3

* `BreakpointsQualifier` and `AdaptiveLayout.container` now skip the `BreakpointsSetting` lookup when you supply both breakpoints, avoiding unnecessary rebuilds.
* Fixed a skipped fade in `AdaptiveLayout` and `AdaptiveLayout.container` when you enable transitions and change the layout category in the same frame.
* Fixed a bug on Flutter 3.3.9 where changing a panel's width and breakpoints together could select the wrong layout, lose state or restart a fade. Updating inherited and explicit breakpoints together now validates the new pair.
* Fixed a web playground accessibility issue in Chrome. After you click **Reset**, the **Fade duration** slider now reports **Instant** to assistive technology immediately.

## 2.1.2

* Added fade duration and reduced-motion controls to the web playground. Try them in Screen or Container mode. The preview respects your device's reduced-motion setting.

## 2.1.1

* Fixed a bug in `AdaptiveLayout` and `AdaptiveLayout.container` that let taps and clicks reach invisible controls during a fade. Controls now respond as soon as the layout becomes visible.
* Fixed a timing bug that shortened fades when the platform requested reduced motion but the nearest `MediaQuery` allowed animations. Both constructors now use the full configured duration in that case.
* Both constructors now keep an unchanged `child` in place when switching between two sizes that have no builder. This avoids unnecessary rebuilds while preserving category fades.
* Documented how to use container layouts and fades with `Expanded`, `SliverToBoxAdapter` and `IntrinsicWidth`.

## 2.1.0

* Added `AdaptiveLayout.container` to choose a layout by the maximum width a parent allows. Unbounded width selects the large layout. The default `AdaptiveLayout` still uses the shortest side of the screen.
* Container layouts use the same inclusive breakpoints, inherited `BreakpointsSetting` and `child` fallback. Pass `smallBreakpoint` or `mediumBreakpoint` directly to the new constructor to override either threshold.
* Both constructors now accept `transitionDuration` and `transitionCurve` to fade in the selected layout when its category changes. Transitions are off by default and respect reduced motion. Only the current layout stays mounted, so a shared child can use a stable `GlobalKey`.
* Added an interactive web demo to the example app. Resize and rotate a gallery, adjust the breakpoints and compare screen and container sizing.

## 2.0.0

* The built-in qualifier now skips builder calls for unrelated media changes such as keyboard insets.
* Changing screen sizes, replacing the active builder or switching qualifiers drops the previous subscriptions while preserving compatible child state. This also applies when the screen size or qualifier type stays the same.
* Added const constructors for `BreakpointsQualifier` and `ScreenSizeQualifier`.
* **Breaking change** — `BreakpointsQualifier.qualify` now throws `ArgumentError` in all build modes if either resolved breakpoint is negative or non-finite, or if the small breakpoint exceeds the medium breakpoint.
* To skip medium, set both breakpoints to the previous small threshold. To skip small on positive surfaces, set the small breakpoint to zero. Use a custom `ScreenSizeQualifier` for layouts that previously relied on infinity.
* Defaults, override precedence and inclusive boundaries are unchanged.
* Corrected the minimum Flutter version to 3.3.9, the first stable release that bundles Dart 2.18.5. The Dart requirement is unchanged.
* Documented fractional breakpoints and when a missing builder falls back to `child` or throws `UnimplementedError`.

## 1.1.0

* Added Dart 3 support — the SDK constraint is now `>=2.18.5 <4.0.0`
* Relicensed from BSD 3-Clause to MIT
* Rewrote `README.md` with a breakpoint reference table, an API reference and an FAQ
* Added golden tests covering screen size selection, the inclusive breakpoint boundaries, both breakpoint override paths and the `child` fallback
* Added a GitHub Actions workflow that analyzes and tests pull requests targeting `main`
* No changes to the public API — upgrading from 1.0.x requires no code changes

## 1.0.2

* Fixed gallery in `README.md`

## 1.0.1

* Added flutter docs
* Switched to `UnimplementedError` if neither builder function nor `child` widget is provided to `AdaptiveLayout`
* Added gallery section to `README.md` 

## 1.0.0

* Initial release
