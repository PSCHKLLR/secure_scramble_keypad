/// Randomized PIN entry for Flutter with Android and iOS privacy controls.
///
/// Create a `KeypadController` for each entry flow and pass it to
/// `SecureScrambleKeypad` with a stable `onCompleted` handler.
/// Use `KeypadState` for feedback and dispose the controller when
/// the flow ends. The host app handles verification and retry limits.
library;

export 'src/platform/platform_interface.dart';
export 'src/controller/keypad_lifecycle_clear_policy.dart';
export 'src/controller/keypad_state.dart';
export 'src/controller/keypad_controller.dart' show KeypadController;
export 'src/widgets/secure_scramble_keypad.dart';
