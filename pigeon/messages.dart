import 'package:pigeon/pigeon.dart';

// This file is where you define the interface between Dart code and host
// platform code. After editing this file, run
//   dart run pigeon --input pigeon/messages.dart
// to re-generate all of the output files.
//
// If you add new platforms to your plugin, add the corresponding output
// options in the PigeonOptions below.
//
// To learn more about Pigeon, see https://pub.dev/packages/pigeon.

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'secure_scramble_keypad',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/dev/pschkllr/secure_scramble_keypad/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.pschkllr.secure_scramble_keypad'),
    swiftOut: [
      'ios/secure_scramble_keypad/Sources/secure_scramble_keypad/Messages.g.swift',
    ],
  ),
)
@HostApi()
abstract class SecureScrambleKeypadPluginApi {
  /// Returns the system version of the host platform.
  String getPlatformVersion();
}
