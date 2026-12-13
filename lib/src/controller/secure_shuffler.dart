import 'dart:math';

final class SecureShuffler {
  final Random _random = Random.secure();

  List<int> shuffleDigits() {
    final digits = List<int>.generate(10, (index) => index);
    digits.shuffle(_random);
    return digits;
  }
}
