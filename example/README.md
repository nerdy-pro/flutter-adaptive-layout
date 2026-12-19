# Adaptive layout examples

## Interactive web demo

[Open the playground](https://nerdy-pro.github.io/flutter-adaptive-layout/)
or run it locally with Flutter 3.50.3 from the repository root.

```sh
flutter pub get
cd example
flutter run -d chrome --target lib/demo/main.dart
```

Drag the lower-right handle to resize the gallery. The size readout is in
logical pixels, even when the preview scales down to fit your browser.
**Screen** uses `AdaptiveLayout` with a simulated `MediaQuery`. **Container**
uses `AdaptiveLayout.container` with the preview's width. Rotate the preview
to compare them. Set both breakpoints to the same value to skip medium.

### Try a fade

1. Select **Reset**. In either sizing mode, move **Fade duration** from
   **Instant** to **1000 ms**. The slider moves in 50 ms steps.
2. Select **400**, then **401**. The gallery fades from transparent to
   visible as it switches to two columns. Select **600** during the fade.
   The gallery stays in the same category, so the fade continues.
3. Switch back to **400** and turn on **Reduce motion** during the fade.
   The preview becomes fully visible immediately. Turn the switch off to
   try the same duration again.

The switch affects only the preview. If your device requests reduced motion,
the preview always switches instantly. **Reset** clears the simulation and
restores the default **Instant** duration.

### Build and host the demo

Use Flutter 3.50.3 for the web demo. It includes the [Flutter web slider
fix](https://github.com/flutter/flutter/pull/187217) that keeps the value
reported to assistive technology in sync after a click. Run these commands
in `example/` after installing dependencies.

```sh
flutter analyze --no-pub lib/demo
flutter test --no-pub --platform chrome test/demo_test.dart test/demo_web_test.dart
flutter build web --release --no-pub --no-web-resources-cdn \
  --target lib/demo/main.dart --base-href /flutter-adaptive-layout/
```

Serve the contents of `build/web/` at `/flutter-adaptive-layout/`. For a
server that hosts the demo at the root, use `--base-href /` instead.

### Deploy to GitHub Pages

Select **GitHub Actions** as the repository's [Pages publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages).
The [Web demo workflow](../.github/workflows/demo.yml) runs when a pull
request targets `main` or a push reaches `main` and changes the library,
playground, web assets, demo tests, package manifests or deployment tooling.
Documentation-only changes skip the workflow.

Pull requests run the Chrome tests, build the release and test it on a
local server. Only a successful build from `main` can upload and deploy the
Pages artifact. To redeploy manually, run **Web demo** on `main` in GitHub
Actions or use `gh workflow run demo.yml --ref main`.

After deployment, the workflow opens the reported Pages URL in Chrome.
It checks the commit ID in `index.html` and the SHA-256 of the `main.dart.js`
that Chrome loaded against the build. While Pages updates, the check tries
up to ten times with ten seconds between attempts.

The [same browser test](../.github/scripts/demo/smoke.mjs) runs locally in
CI and on the deployed site. It checks that **Screen** changes from Small
to Medium at 400 → 401 px. It then switches to **Container** and checks
that changing the width from 600 to 601 px selects Large while the height
stays at 401 px. If this check fails, inspect **Verify the deployed
playground** for the revision, checksum and last control tested. A failed
live check leaves the deployment in place.

### Check the accessible fade duration

Open the release build in Chrome and enable Flutter accessibility. Repeat
these steps in **Screen** and **Container** modes.

1. Focus **Fade duration** and press the right arrow until Chrome reports
   **1000 milliseconds** in its accessibility tree.
2. Click **Reset** with the mouse. Before touching the slider again, check
   that its accessible value and visible label both read **Instant**.
3. Focus the slider and press the right arrow once. Chrome should report
   **50 milliseconds**. The left arrow should return it to **Instant**.

The widget tests check Flutter's semantics in both sizing modes. The
Chrome test checks the slider's `aria-valuetext` in the first frame after
Reset. The manual check verifies what Chrome exposes to assistive technology
in a release build.

## Adaptive layout counter

The counter uses `AdaptiveLayout` to switch between a full-width page and
centered cards. Tap **Increment**, then resize the window across a breakpoint.
The new layout fades in over 200 milliseconds. A stable `GlobalKey` keeps
the counter state as its surrounding widgets change. With reduced motion
enabled, the layout switches instantly.

## Build the Android example

Use Flutter 3.44.9 and Android SDK Platform 36 with Build Tools 36.0.0 and
NDK 28.2.13676358. The Gradle build works with JDK 17 or 21.
Run `flutter doctor -v` to check which Java and Android SDK installations
Flutter uses.

Run these commands from the repository root.

```sh
flutter pub get
cd example
flutter build apk --debug --no-pub
```

The APK is written to `build/app/outputs/flutter-apk/app-debug.apk` under
`example/`. To launch the app on a connected device or emulator, run
`flutter run` from the same directory.

The Android project pins Gradle 9.1.0, Android Gradle Plugin 9.0.1 and
Kotlin 2.3.20. It targets Java 17 bytecode. These build tools apply only
to the example. The package still supports Flutter 3.3.9.
