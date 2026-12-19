import 'dart:math';

/// Generates keypad layouts using [Random.secure].
final class SecureShuffler {
  final Random _random = Random.secure();

  /// Returns a new permutation containing each decimal digit exactly once.
  List<int> shuffleDigits() {
    final digits = List<int>.generate(10, (index) => index);
    digits.shuffle(_random);
    return digits;
  }
}
