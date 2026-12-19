# AGENTS.md

Guidance for coding agents working in this repository.

## What this is

`flutter_adaptive_layout` — a published pub.dev package (see `homepage` in `pubspec.yaml`) that picks a widget layout by screen size or available container width. The library lives under `lib/`. The standalone Flutter app in `example/` depends on the package via a `path:` reference.

## Commands

```shell
flutter pub get               # from the root; also resolves example/
flutter analyze lib test tool # analyze the package and CI tooling
flutter test                  # widget and golden tests for AdaptiveLayout
flutter test --coverage --coverage-path build/coverage/raw.info && dart tool/coverage.dart
flutter test --no-pub tool/coverage_test.dart # check coverage filtering and totals
flutter test --plain-name "<name>" # a single case
flutter test --update-goldens # rewrite test/goldens/*.png after an intentional change
(cd example && flutter analyze lib test && flutter test) # check the example app and web demo
(cd example && flutter run)   # counter example
(cd example && flutter run -d chrome --target lib/demo/main.dart) # interactive web demo
flutter pub publish --dry-run
```

`example/test/widget_test.dart` taps the Increment button and checks that the counter changes from 0 to 1 and survives resizing. Run it from the example directory.

`example/lib/demo/main.dart` is a separate entry point for the [web playground](example/README.md#interactive-web-demo). Keep the simulated dimensions independent of the browser window. The selected `AdaptiveLayout` builder supplies both the gallery and the category badge.

The [Web demo workflow](.github/workflows/demo.yml) uses Flutter 3.50.3 for the web slider accessibility fix. It runs `demo_test.dart` and `demo_web_test.dart` in Chrome, builds the release and tests it on a local server. The [browser test](example/test/demo_web_test.dart) checks the slider's HTML accessibility value after Reset.

Relevant pushes to `main` automatically [deploy the playground](example/README.md#deploy-to-github-pages). Manual runs on `main` can redeploy it. Pull requests only build and test. Keep the shared path filter in sync with new demo inputs and restrict Pages write access to the deployment job. The read-only [smoke test](.github/scripts/demo/smoke.mjs) verifies the deployed revision, JavaScript checksum and breakpoint changes in both sizing modes. Update its accessible control names and expected captions alongside playground changes.

The **Analyze & test** job on pull requests targeting `main` and the **Publish to pub.dev** job on `vX.Y.Z` tags run the full package and example suites on `ubuntu-latest` with Flutter pinned to 3.44.9. The pin keeps goldens stable. Bump it only alongside regenerated goldens.

On pull requests, the pinned job also collects [line coverage](README.md#checking-package-test-coverage). `tool/coverage.dart` filters that run to hand-written library code and produces the CI summary and `build/coverage/lcov.info`. Keep example coverage separate.

Pull requests also run the [minimum Flutter check](README.md#checking-the-minimum-flutter-version). It reads the lower bound from `environment.flutter` in the root `pubspec.yaml`, analyzes both `lib/` directories, runs the container update tests and builds the example bundle. Keep this check independent of the golden test pin.

The [latest stable Flutter check](README.md#checking-the-latest-stable-flutter-sdk) follows the stable channel on pull requests. It analyzes the package, tooling, example and benchmarks. It runs the coverage tool and example suites and names the widget and transition test files explicitly to keep golden comparisons on the pinned SDK.

## Testing

`test/adaptive_layout_test.dart` uses widget assertions to check live breakpoint updates, override precedence, fractional boundaries, custom qualifiers, and missing builders. Reuse the same `AdaptiveLayout` instance when testing inherited updates so a parent rebuild cannot mask a missed notification.

`test/adaptive_layout_container_test.dart` checks simultaneous width and breakpoint changes. Keep this file compatible with the minimum Flutter SDK. On Flutter 3.3.9, a descendant of `LayoutBuilder` can observe new inherited settings before the layout callback receives the new width.

`test/adaptive_layout_transition_test.dart` covers the optional category fade, including rapid changes, same-category updates, reduced motion and child state. Both constructors switch instantly by default. A positive `transitionDuration` fades in just the selected layout so a shared `GlobalKey` stays unique.

`test/adaptive_layout_golden_test.dart` covers the three default screen sizes, rotation invariance, both inclusive breakpoint boundaries, a `BreakpointsQualifier` override, a `BreakpointsSetting` override, and the fallback to a bare `child` with nine golden images.

Constraints the fixtures deliberately obey — preserve them when adding cases:

- **No text and no Material theming.** Layouts are solid colours only. Glyph metrics and theme defaults drift between Flutter versions and would make goldens fail for reasons unrelated to this package. The harness is `MediaQuery.fromView` + `Directionality`, not `MaterialApp`.
- **Each screen size renders a visibly different shape** (full bleed / centred square / sidebar row), so a golden that picked the wrong `ScreenSize` fails on obvious pixels rather than subtle spacing.
- **Every golden must be byte-unique.** Two identical goldens mean a case is asserting nothing — this already caught an override test whose breakpoints did not actually reclassify the surface. Check with `md5 -q test/goldens/*.png | sort -u | wc -l`.
- Surface size is set via `tester.view.physicalSize` with `devicePixelRatio = 1.0` and `addTearDown(tester.view.reset)`.

Goldens are rendered by the host's Skia build, so they are committed as the reference and may differ on another platform. Regenerate with `--update-goldens` only when a layout change is intended, and eyeball the resulting PNGs before committing. If CI reports a golden mismatch that does not reproduce locally, download the `golden-failures` artifact to see the diff — and treat it as a platform difference to fix in the workflow, not a reason to regenerate against Linux output.

## Architecture

`AdaptiveLayout` uses a `ScreenSizeQualifier` to select the matching builder. The opt-in `AdaptiveLayout.container` uses `LayoutBuilder` to read `BoxConstraints.maxWidth` without subscribing to `MediaQuery`. Unbounded width selects large.

- `lib/layout/adaptive_layout.dart` — `AdaptiveLayout`, a `StatelessWidget`. Resolves `smallBuilder`/`mediumBuilder`/`largeBuilder` with a `builder?.call(context, child) ?? child` fallback, and throws `UnimplementedError` when both the matched builder and `child` are null. The selected builder receives `child`. Changing wrappers can recreate its state unless the caller preserves it.
- `lib/qualifiers/screen_size_qualifier.dart` — the extension point. Any custom sizing strategy implements `ScreenSize qualify(BuildContext)` and is passed as `AdaptiveLayout.qualifier`.
- `lib/qualifiers/breakpoints_qualifier.dart` — exports only `BreakpointsQualifier` and `BreakpointsSetting` to keep the resolver internal.
- `lib/src/breakpoints.dart` — implements the default qualifier, inherited settings and the shared breakpoint resolver. The selector caches both effective thresholds and either the full view size or the container width. Changes to these inputs rebuild the layout even within one category.
- `lib/flutter_adaptive_layout.dart` — the barrel. It is the only public entrypoint; a new public type is invisible to consumers until exported here.

### Breakpoint resolution order

`BreakpointsQualifier.qualify` and the built-in layout selector share the same resolution order. The first non-null value wins independently for each breakpoint.

1. `smallBreakpoint` / `mediumBreakpoint` passed to `BreakpointsQualifier` or `AdaptiveLayout.container`
2. the nearest ancestor `BreakpointsSetting` (via `dependOnInheritedWidgetOfExactType`)
3. the private `_defaultSmallBreakpoint` = 400 / `_defaultMediumBreakpoint` = 600

Both comparisons use `<=`, so a breakpoint value belongs to the *smaller* bucket. Screen sizing uses `MediaQuery.of(context).size.shortestSide` to keep the category stable on rotation. Container sizing uses only the available width.

`AdaptiveLayout` defaults to `const BreakpointsQualifier()`. On Flutter 3.3.9, `MediaQuery.sizeOf` is unavailable. The private selector filters unrelated notifications and keeps the selected builder’s inherited dependencies separate. Custom qualifiers and selected builders read inherited dependencies in separate contexts. When the sizing strategy or screen category changes, keep compatible output mounted while replacing the previous dependency reader.

## Conventions

- Imports inside `lib/` use absolute `package:flutter_adaptive_layout/...` paths, not relative ones. Match that.
- Every public member carries a `///` doc comment referencing related types in `[Brackets]` — these render on pub.dev, so new public API needs them.
- A user-visible change means four coordinated edits, as the git history shows: the code, a new section at the top of `CHANGELOG.md`, a `version:` bump in `pubspec.yaml`, and the matching snippet in `README.md`.
- README image links point at `raw.githubusercontent.com` URLs pinned to a release tag. pub.dev cannot resolve repo-relative paths, and a `blob/` URL serves HTML rather than image bytes — both forms shipped broken in earlier releases.

## Releasing

Pushing a `vX.Y.Z` tag starts `.github/workflows/publish.yml` and can publish the package immediately. The workflow rejects tags whose version differs from `version:` in `pubspec.yaml`.

1. Bump `version:` in `pubspec.yaml` and add a `## X.Y.Z` section at the top of `CHANGELOG.md`.
2. Update the `^X.Y.Z` install snippet in `README.md`.
3. Repoint the three gallery image URLs in `README.md` to the new tag. Skipping this leaves the published page showing the previous release's screenshots.
4. Commit the release changes, tag the release commit as `vX.Y.Z`, and push the tag when ready to publish.
5. Wait for the Publish workflow to verify the tag, run analysis and tests, validate the package, publish to pub.dev and verify the hosted release.
6. Confirm the new version is available on pub.dev, then publish the GitHub release using the existing tag. This release event does not trigger a second publication.

Only the publish job uses OIDC, so pub.dev's Admin → Automated publishing must be enabled for this repository with tag pattern `v{{version}}`. The workflow runs from the tagged commit, so a tag predating a workflow change uses the old file.

After upload, the read-only [verification workflow](.github/workflows/verify.yml) checks the archive and runs the tagged example against the exact hosted dependency. If verification fails, [retry verification](README.md#verifying-a-published-release) from `main` using the existing tag. Do not rerun the upload or push the tag again.
