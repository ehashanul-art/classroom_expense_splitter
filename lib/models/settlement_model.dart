class SettlementTransaction {
  final String fromName;
  final String toName;
  final String toEmail; // We need this to get the bKash number
  final double amount;

  SettlementTransaction({
    required this.fromName,
    required this.toName,
    required this.toEmail,
    required this.amount,
  });
}
