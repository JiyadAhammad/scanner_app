import 'package:flutter_test/flutter_test.dart';
import 'package:scanner_app/parsers/card_parser.dart';

void main() {
  group('Card Parser Tests', () {
    test('Should parse a clean card correctly', () {
      String rawOCR = '''
BANK NAME
4242 4242 4242 4242
VALID THRU 12/25
JOHN DOE
''';
      var card = parseCard(rawOCR);
      expect(card.cardNumber, '4242424242424242');
      expect(card.expiryDate, '12/25');
      expect(card.cardHolderName, 'JOHN DOE');
    });

    test('Should handle O vs 0 and I vs 1', () {
      String rawOCR = '''
4242 4242 4242 4242
O1/25
J0HN D0E
''';
      var card = parseCard(rawOCR);
      expect(card.cardNumber, '4242424242424242');
      expect(card.expiryDate, '01/25');
      expect(card.cardHolderName, 'JOHN DOE');
    });

    test('Should recover heavily misread ML Kit card OCR', () {
      String rawOCR = '''
Central Bank of India
eSsRaCENTRAL" TOYOU SINCE 1911
nternational Debit Card
6522
)
VALID
FROM
b522 8130 4eo uusG
VALID
01/23
THRU
12/27
DEBIT & PREPAID
J1TAD AHAMMED
PLATINUM
RuPay
''';
      var card = parseCard(rawOCR);
      expect(card.cardNumber, '6522813041004450');
      expect(card.expiryDate, '12/27');
      expect(card.cardHolderName, 'JITAD AHAMMED');
    });

    test('Should ignore invalid numbers', () {
      String rawOCR = '''
1234 5678 1234 5678
4242 4242 4242 4242
10/24
''';
      // The first number is invalid per Luhn, second is valid
      var card = parseCard(rawOCR);
      expect(card.cardNumber, '4242424242424242');
      expect(card.expiryDate, '10/24');
    });

    test('Should throw exception if no valid card number', () {
      String rawOCR = '''
1234 5678 1234 5678
10/24
JOHN DOE
''';
      expect(() => parseCard(rawOCR), throwsException);
    });
  });
}
