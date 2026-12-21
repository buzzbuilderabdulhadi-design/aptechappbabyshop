import 'package:flutter_test/flutter_test.dart';
import 'package:babyshophub/core/utils.dart';

void main() {
  group('utils', () {
    test('formatPrice', () {
      expect(formatPrice(0), r'$0.00');
      expect(formatPrice(12.5), r'$12.50');
    });

    test('initialsFromName', () {
      expect(initialsFromName('Jane Doe'), 'JD');
      expect(initialsFromName('Jane'), 'J');
      expect(initialsFromName('  '), 'U');
    });

    test('friendlyFirebaseError maps known codes', () {
      expect(friendlyFirebaseError('wrong-password'), 'Incorrect email or password.');
      expect(friendlyFirebaseError('email-already-in-use'), 'An account with this email already exists.');
      expect(friendlyFirebaseError('unknown'), 'Something went wrong. Please try again.');
    });
  });
}
