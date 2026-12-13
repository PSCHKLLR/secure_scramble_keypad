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
}
