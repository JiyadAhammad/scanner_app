bool isValidCard(String cardNumber) {
  String digits = cardNumber.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return false;
  
  int sum = 0;
  bool isSecond = false;
  
  for (int i = digits.length - 1; i >= 0; i--) {
    int d = int.parse(digits[i]);
    if (isSecond) {
      d = d * 2;
      if (d > 9) {
        d -= 9;
      }
    }
    sum += d;
    isSecond = !isSecond;
  }
  return sum % 10 == 0;
}
