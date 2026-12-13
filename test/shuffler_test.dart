import 'package:flutter_test/flutter_test.dart';
import 'package:secure_scramble_keypad/src/controller/secure_shuffler.dart';

void main() {
  test('returns a fresh permutation of digits on each call', () {
    final shuffler = SecureShuffler();
    final expected = List<int>.generate(10, (index) => index);

    final first = shuffler.shuffleDigits();
    final second = shuffler.shuffleDigits();

    expect(first, unorderedEquals(expected));
    expect(second, unorderedEquals(expected));
    expect(second, isNot(same(first)));
  });

  test('distributes digits across all positions', () {
    final shuffler = SecureShuffler();
    const iterations = 10000;

    final counts = List.generate(
      10,
      (_) => List<int>.filled(10, 0),
    );

    for (var i = 0; i < iterations; i++) {
      final digits = shuffler.shuffleDigits();

      for (var position = 0; position < digits.length; position++) {
        final digit = digits[position];
        counts[digit][position]++;
      }
    }

    for (var digit = 0; digit < 10; digit++) {
      for (var position = 0; position < 10; position++) {
        expect(
          counts[digit][position],
          inInclusiveRange(750, 1250),
          reason: 'Unexpected frequency for $digit at $position',
        );
      }
    }
  });
}
