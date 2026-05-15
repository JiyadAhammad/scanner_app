class BankDetails {
  final String accountHolderName;
  final String accountNumber;
  final String? ifscCode;

  BankDetails({
    required this.accountHolderName,
    required this.accountNumber,
    this.ifscCode,
  });
}
