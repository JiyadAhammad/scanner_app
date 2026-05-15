import 'package:flutter_test/flutter_test.dart';
import 'package:scanner_app/parsers/luhn_validator.dart';

void main() {
  group('Luhn Validator Tests', () {
    test('Valid card number should return true', () {
      // Test with a known valid test card number (e.g. Visa test card)
      expect(isValidCard('4242 4242 4242 4242'), isTrue);
      expect(isValidCard('4242424242424242'), isTrue);
    });

    test('Invalid card number should return false', () {
      expect(isValidCard('4242 4242 4242 4243'), isFalse);
    });

    test('Empty or non-numeric string should return false', () {
      expect(isValidCard(''), isFalse);
      expect(isValidCard('abcd'), isFalse);
    });
  });
}
