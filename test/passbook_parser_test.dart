import 'package:flutter_test/flutter_test.dart';
import 'package:scanner_app/parsers/passbook_parser.dart';

void main() {
  group('Passbook Parser Tests', () {
    test('Should parse clean passbook correctly', () {
      String rawOCR = '''
BANK NAME
A/C No: 123456789012
IFSC Code: SBIN0001234
Name: JANE DOE
Branch: MAIN
''';
      var bank = parsePassbook(rawOCR);
      expect(bank.accountNumber, '123456789012');
      expect(bank.ifscCode, 'SBIN0001234');
      expect(bank.accountHolderName, 'JANE DOE');
    });

    test('Should extract account number correctly among multiple numbers', () {
      String rawOCR = '''
CIF: 987654321
A/C: 123456789012
Phone: 9999999999
Name JANE DOE
''';
      var bank = parsePassbook(rawOCR);
      expect(bank.accountNumber, '123456789012');
      expect(bank.accountHolderName, 'JANE DOE');
    });

    test('Should handle O vs 0 in IFSC', () {
      String rawOCR = '''
A/C: 123456789012
IFSC SBINOOO1234
Name JANE DOE
''';
      var bank = parsePassbook(rawOCR);
      expect(bank.accountNumber, '123456789012');
      expect(bank.ifscCode, 'SBIN0001234'); // 5th char should be forced to 0 or handled by regex
    });

    test('Should extract name from noisy text without keywords', () {
      String rawOCR = '''
STATE BANK OF INDIA
123456789012
SBIN0001234
JANE DOE
12/12/2020
''';
      var bank = parsePassbook(rawOCR);
      expect(bank.accountNumber, '123456789012');
      expect(bank.ifscCode, 'SBIN0001234');
      expect(bank.accountHolderName, 'JANE DOE');
    });
  });
}
