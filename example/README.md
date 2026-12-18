# Adaptive layout counter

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
