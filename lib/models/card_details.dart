class CardDetails {
  final String cardNumber;
  final String expiryDate;
  final String? cardHolderName;

  CardDetails({
    required this.cardNumber,
    required this.expiryDate,
    this.cardHolderName,
  });
}
