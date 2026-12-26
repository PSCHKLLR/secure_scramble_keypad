---
title: Installation
description: Install from a reviewed checkout and configure Android or iOS.
---

## Package and SDK requirements

**Version 1.1.0 documentation:** check the [package listing](https://pub.dev/packages/secure_scramble_keypad) for availability before using the hosted dependency. If 1.1.0 is not yet available, use the local checkout below.

| Component | Declared requirement |
| --- | --- |
| Flutter | 3.27.0 or newer |
| Dart | 3.6.0 to below 4.0.0 |
| Android | API 24 or newer |
| iOS | 15.0 or newer |

When 1.1.0 is listed on pub.dev, add `secure_scramble_keypad: ^1.1.0` to your app dependencies. Alternatively, place a local checkout beside your Flutter app and add this entry under your existing app dependencies:

```yaml
dependencies:
  secure_scramble_keypad:
    path: ../secure_scramble_keypad
```

Adjust the relative path to your checkout, run `flutter pub get` in the consuming app, then rebuild it to register the native plugin.

## Android setup

- Ensure the host app's resolved `minSdk` is at least 24.
- The plugin compiles against SDK Platform 36 and targets Java and Kotlin bytecode 17. Install SDK Platform 36 and JDK 17.
- Use Android Gradle Plugin 8.9.1 or newer with compatible Gradle and Kotlin versions. The Flutter 3.27.0 stock Android template needs a build-tool upgrade for compileSdk 36. The verified floor configuration used AGP 8.10.1, Gradle 8.11.1 and Kotlin 2.2.21.
- Preserve the plugin's `android.permission.DETECT_SCREEN_RECORDING` declaration in the merged manifest to enable recording detection on Android 15+. It is a normal permission, not a runtime permission prompt.

See the [Android build configuration](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/f2b0ac85fb4b37756a2fc9870b69bee0f09d08d3/android/build.gradle.kts) and [plugin manifest](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/f2b0ac85fb4b37756a2fc9870b69bee0f09d08d3/android/src/main/AndroidManifest.xml).

## iOS setup

Set the Runner deployment target to iOS 15.0 or later across build configurations.

- Swift Package Manager: let Flutter integrate the [Swift package](https://github.com/PSCHKLLR/secure_scramble_keypad/blob/f2b0ac85fb4b37756a2fc9870b69bee0f09d08d3/ios/secure_scramble_keypad/Package.swift) with its generated FlutterFramework dependency.
- CocoaPods: set a matching target in the host Podfile (for example, `platform :ios, '15.0'`), run `pod install` from the host's ios directory, then open Runner.xcworkspace when building in Xcode.

Both integrations use the same Swift source and privacy manifest. Do not manually add a second copy of the plugin.

Read [platform support and limitations](platform-support.md) before relying on privacy controls, then follow the [example](examples.md).
