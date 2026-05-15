import '../models/card_details.dart';
import 'luhn_validator.dart';

CardDetails parseCard(String rawText) {
  // Normalize visually similar characters
  String normalizedText = rawText.replaceAll('O', '0').replaceAll('I', '1').replaceAll('l', '1');
  
  // Try to find a valid card number using regex
  // Card numbers can be formatted with spaces or dashes. Look for 13 to 19 digits.
  RegExp numberPattern = RegExp(r'(?:\d[ -]*?){13,19}');
  Iterable<RegExpMatch> matches = numberPattern.allMatches(normalizedText);
  
  String bestCardNumber = '';
  for (var match in matches) {
    String potentialNumber = match.group(0) ?? '';
    String digitsOnly = potentialNumber.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length >= 13 && digitsOnly.length <= 19) {
      if (isValidCard(digitsOnly)) {
        bestCardNumber = digitsOnly;
        break;
      }
    }
  }

  if (bestCardNumber.isEmpty) {
    throw Exception('No valid card number found');
  }

  // Remove all card-like numbers from the text so we don't match its parts for expiry
  String textWithoutCard = normalizedText.replaceAll(RegExp(r'(?:\d[ -]*?){13,19}'), '');

  // Find expiry date
  // formats: MM/YY, MM-YY, MMYY
  RegExp expiryPattern = RegExp(r'\b(0[1-9]|1[0-2])[ /.-]*(2[4-9]|[3-9]\d)\b');
  var expiryMatch = expiryPattern.firstMatch(textWithoutCard);
  String expiryDate = '';
  if (expiryMatch != null) {
    String month = expiryMatch.group(1)!;
    String year = expiryMatch.group(2)!;
    expiryDate = '$month/$year';
  }

  // Find Name
  List<String> lines = rawText.split('\n');
  String? cardHolderName;
  
  List<String> ignoreWords = [
    'BANK', 'VISA', 'MASTER', 'MASTERCARD', 'CREDIT', 'DEBIT', 'CARD', 'VALID', 
    'THRU', 'RUPEE', 'RUPEES', 'PLATINUM', 'GOLD', 'REWARDS', 'EXP', 'MONTH', 'YEAR'
  ];
  
  for (String line in lines) {
    String cleanLine = line.trim();
    if (cleanLine.isEmpty) continue;
    
    if (RegExp(r'^[a-zA-Z\s]+$').hasMatch(cleanLine)) {
       bool isIgnored = ignoreWords.any((word) => cleanLine.toUpperCase().contains(word));
       if (!isIgnored) {
         List<String> words = cleanLine.split(' ').where((w) => w.isNotEmpty).toList();
         if (words.length >= 2 && cleanLine.length > 5) {
            cardHolderName = cleanLine;
         }
       }
    }
  }

  return CardDetails(
    cardNumber: bestCardNumber,
    expiryDate: expiryDate,
    cardHolderName: cardHolderName,
  );
}
