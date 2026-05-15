import '../models/bank_details.dart';

BankDetails parsePassbook(String rawText) {
  String normalizedText = rawText.replaceAll('O', '0').replaceAll('I', '1').replaceAll('l', '1');

  // Extract Account Number
  RegExp accountKeyword = RegExp(r'(A/C|ACCOUNT|ACCT|ACC)\s*[:.-]?\s*(\d{9,18})', caseSensitive: false);
  var accMatch = accountKeyword.firstMatch(normalizedText);
  String accountNumber = '';
  
  if (accMatch != null) {
    accountNumber = accMatch.group(2)!;
  } else {
    RegExp allNumbers = RegExp(r'\b\d{9,18}\b');
    var matches = allNumbers.allMatches(normalizedText);
    if (matches.isNotEmpty) {
      accountNumber = matches.map((m) => m.group(0)!).reduce((a, b) => a.length > b.length ? a : b);
    }
  }

  if (accountNumber.isEmpty) {
    throw Exception('Account number not found');
  }

  // Extract IFSC Code
  RegExp ifscPattern = RegExp(r'\b([A-Z]{4})[0O]([A-Z0-9]{6})\b', caseSensitive: false);
  var ifscMatch = ifscPattern.firstMatch(rawText.toUpperCase());
  String? ifscCode;
  
  if (ifscMatch != null) {
    String branch = ifscMatch.group(2)!.replaceAll('O', '0');
    ifscCode = '${ifscMatch.group(1)}0$branch'.toUpperCase();
  } else {
    RegExp explicitIfsc = RegExp(r'IFSC\s*[:.-]?\s*([A-Z0-9]{11})', caseSensitive: false);
    var explicitMatch = explicitIfsc.firstMatch(rawText.toUpperCase());
    if (explicitMatch != null) {
      String branch = explicitMatch.group(1)!.substring(4).replaceAll('O', '0');
      ifscCode = '${explicitMatch.group(1)!.substring(0, 4)}0${branch.substring(1)}';
    }
  }

  // Extract Account Holder Name
  String accountHolderName = 'Unknown';
  RegExp namePattern = RegExp(r'\b(?:NAME|MR\.|MRS\.|MS\.)[ \t]*[:.-]?[ \t]*([A-Za-z ]+)', caseSensitive: false);
  var nameMatch = namePattern.firstMatch(rawText);
  
  if (nameMatch != null) {
    accountHolderName = nameMatch.group(1)!.trim();
  } else {
     List<String> lines = rawText.split('\n');
     for (String line in lines) {
       String cleanLine = line.trim();
       if (cleanLine.length > 5 && RegExp(r'^[a-zA-Z\s]+$').hasMatch(cleanLine) && !cleanLine.toUpperCase().contains('BANK') && !cleanLine.toUpperCase().contains('BRANCH')) {
         List<String> words = cleanLine.split(' ').where((w) => w.isNotEmpty).toList();
         if (words.length >= 2) {
            accountHolderName = cleanLine;
            break;
         }
       }
     }
  }

  return BankDetails(
    accountHolderName: accountHolderName,
    accountNumber: accountNumber,
    ifscCode: ifscCode,
  );
}
