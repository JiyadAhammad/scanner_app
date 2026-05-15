import 'dart:developer';

import '../models/card_details.dart';
import 'luhn_validator.dart';

CardDetails parseCard(String rawText) {
  log('$rawText ');
  String cardNumber = _extractCardNumber(rawText);

  if (cardNumber.isEmpty) {
    throw Exception('No valid card number found');
  }

  return CardDetails(
    cardNumber: cardNumber,
    expiryDate: _extractExpiryDate(rawText),
    cardHolderName: _extractCardHolderName(rawText),
  );
}

String _extractCardNumber(String rawText) {
  RegExp numberPattern = RegExp(
    r'(?:^|[^0-9A-Za-z])(([0-9OoilIl|][\s\-–—]*?){13,19})(?=$|[^0-9A-Za-z])',
    multiLine: true,
  );

  for (var match in numberPattern.allMatches(rawText)) {
    String digitsOnly = _normalizeOcrDigits(match.group(1) ?? '');
    if (digitsOnly.length >= 13 &&
        digitsOnly.length <= 19 &&
        isValidCard(digitsOnly)) {
      return digitsOnly;
    }
  }

  String noisyCardNumber = _extractNoisyOcrCardNumber(rawText);
  if (noisyCardNumber.isNotEmpty) {
    return noisyCardNumber;
  }

  return '';
}

String _extractNoisyOcrCardNumber(String rawText) {
  List<String> tokens = RegExp(r'[0-9A-Za-z|]{3,4}')
      .allMatches(rawText)
      .map((match) => match.group(0)!)
      .where(_isCardishToken)
      .toList();

  for (int start = 0; start < tokens.length; start++) {
    for (int windowSize = 3; windowSize <= 5; windowSize++) {
      int end = start + windowSize;
      if (end > tokens.length) continue;

      List<List<String>> tokenOptions = tokens
          .sublist(start, end)
          .map(_tokenDigitOptions)
          .where((options) => options.isNotEmpty)
          .toList();
      if (tokenOptions.length != windowSize) continue;

      for (String candidate in _combineTokenOptions(tokenOptions)) {
        if (candidate.length >= 13 &&
            candidate.length <= 19 &&
            isValidCard(candidate)) {
          return candidate;
        }
      }
    }
  }

  return '';
}

String _extractExpiryDate(String rawText) {
  String textWithoutCards = rawText.replaceAll(
    RegExp(
      r'(?:^|[^0-9A-Za-z])(([0-9OoilIl|][\s\-–—]*?){13,19})(?=$|[^0-9A-Za-z])',
      multiLine: true,
    ),
    ' ',
  );
  String normalizedText = _normalizeOcrDigitText(textWithoutCards);

  RegExp thruLabelPattern = RegExp(r'\b(THRU|EXP|EXPIRES?)\b');
  RegExp separatedExpiryPattern = RegExp(
    r'\b(0?[1-9]|1[0-2])[\s/.-]+((?:20)?\d{2})\b',
  );
  RegExp compactExpiryPattern = RegExp(r'\b(0[1-9]|1[0-2])(\d{2})\b');

  List<String> normalizedLines = normalizedText.split('\n');
  for (int i = 0; i < normalizedLines.length; i++) {
    if (!thruLabelPattern.hasMatch(normalizedLines[i].toUpperCase())) continue;

    String thruContext = normalizedLines.skip(i).take(3).join(' ');
    RegExpMatch? thruMatch =
        separatedExpiryPattern.firstMatch(thruContext) ??
        compactExpiryPattern.firstMatch(thruContext);
    if (thruMatch != null) {
      return _formatExpiryMatch(thruMatch);
    }
  }

  RegExpMatch? expiryMatch =
      separatedExpiryPattern.firstMatch(normalizedText) ??
      compactExpiryPattern.firstMatch(normalizedText);

  if (expiryMatch == null) return '';

  return _formatExpiryMatch(expiryMatch);
}

String _formatExpiryMatch(RegExpMatch expiryMatch) {
  String month = expiryMatch.group(1)!.padLeft(2, '0');
  String year = expiryMatch.group(2)!;
  if (year.length == 4) {
    year = year.substring(2);
  }

  return '$month/$year';
}

String? _extractCardHolderName(String rawText) {
  List<String> ignoreWords = [
    'BANK',
    'VISA',
    'MASTER',
    'MASTERCARD',
    'CREDIT',
    'DEBIT',
    'CARD',
    'VALID',
    'THRU',
    'RUPEE',
    'RUPEES',
    'PLATINUM',
    'GOLD',
    'REWARDS',
    'EXP',
    'MONTH',
    'YEAR',
  ];

  String? cardHolderName;
  for (String line in rawText.split('\n')) {
    String cleanLine = line.trim();
    if (cleanLine.isEmpty) continue;

    String normalizedName = cleanLine
        .replaceAll('0', 'O')
        .replaceAll('1', 'I')
        .replaceAll(RegExp(r'[^A-Za-z\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (normalizedName.isEmpty) continue;

    bool isIgnored = ignoreWords.any(
      (word) => normalizedName.toUpperCase().contains(word),
    );
    List<String> words = normalizedName
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toList();

    if (!isIgnored && words.length >= 2 && normalizedName.length > 5) {
      cardHolderName = normalizedName;
    }
  }

  return cardHolderName;
}

String _normalizeOcrDigitText(String text) {
  return text
      .replaceAll(RegExp(r'[Oo]'), '0')
      .replaceAll(RegExp(r'[IiLl|]'), '1');
}

String _normalizeOcrDigits(String text) {
  return _normalizeOcrDigitText(text).replaceAll(RegExp(r'\D'), '');
}

bool _isCardishToken(String token) {
  return token.split('').every((char) => _digitAlternatives(char).isNotEmpty);
}

List<String> _tokenDigitOptions(String token) {
  List<String> options = [''];

  for (String char in token.split('')) {
    List<String> digitOptions = _digitAlternatives(char);
    if (digitOptions.isEmpty) return [];

    options = [
      for (String prefix in options)
        for (String digit in digitOptions) '$prefix$digit',
    ];
  }

  Set<String> uniqueOptions = options.toSet();
  if (token.length == 3) {
    uniqueOptions.addAll(options.map((option) => '${option}0'));
  }

  return uniqueOptions.toList();
}

Iterable<String> _combineTokenOptions(List<List<String>> tokenOptions) sync* {
  Iterable<String> combinations = [''];

  for (List<String> options in tokenOptions) {
    combinations = [
      for (String prefix in combinations)
        for (String option in options) '$prefix$option',
    ];
  }

  yield* combinations;
}

List<String> _digitAlternatives(String char) {
  if (RegExp(r'\d').hasMatch(char)) return [char];

  switch (char) {
    case 'O':
    case 'o':
    case 'D':
    case 'Q':
      return ['0'];
    case 'I':
    case 'i':
    case 'l':
    case 'L':
    case '|':
    case 'e':
    case 'E':
      return ['1'];
    case 'Z':
    case 'z':
      return ['2'];
    case 'U':
    case 'u':
      return ['4'];
    case 'S':
    case 's':
      return ['5'];
    case 'b':
      return ['6'];
    case 'B':
      return ['8'];
    case 'G':
      return ['0', '6'];
    case 'g':
      return ['9'];
    default:
      return [];
  }
}
