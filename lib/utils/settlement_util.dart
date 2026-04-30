import 'dart:math';
import '../models/member.dart';
import '../models/settlement_model.dart';

// A private helper class for the algorithm
class _BalanceEntry {
  String email;
  double amount;
  _BalanceEntry(this.email, this.amount);
}

List<SettlementTransaction> calculateSettlements(
    Map<String, double> balances, List<MemberModel> members) {

  final List<SettlementTransaction> settlements = [];

  // Create a map of {email -> name} for easy lookup
  final memberNameMap = {for (var m in members) m.id: m.name};

  // 1. Separate balances into two lists:
  // Creditors (who are owed money, balance > 0)
  final creditors = balances.entries
      .where((e) => e.value > 0.01) // Use a small epsilon
      .map((e) => _BalanceEntry(e.key, e.value))
      .toList();

  // Debtors (who owe money, balance < 0)
  final debtors = balances.entries
      .where((e) => e.value < -0.01)
      .map((e) => _BalanceEntry(e.key, e.value.abs())) // Store as positive
      .toList();

  // 2. Sort both lists for efficiency (optional, but good)
  creditors.sort((a, b) => b.amount.compareTo(a.amount));
  debtors.sort((a, b) => b.amount.compareTo(a.amount));

  // 3. Perform transactions until all debts are settled
  int i = 0; // Creditor pointer
  int j = 0; // Debtor pointer

  while (i < creditors.length && j < debtors.length) {
    final creditor = creditors[i];
    final debtor = debtors[j];

    // Find the amount to be paid (the smaller of the two amounts)
    final paymentAmount = min(creditor.amount, debtor.amount);

    if (paymentAmount < 0.01) break; // Avoid tiny floating point issues

    // Get names, fall back to email if name is missing
    final fromName = memberNameMap[debtor.email] ?? debtor.email;
    final toName = memberNameMap[creditor.email] ?? creditor.email;

    // Create the settlement transaction
    settlements.add(
      SettlementTransaction(
        fromName: fromName,
        toName: toName,
        toEmail: creditor.email, // This is the person to be paid
        amount: paymentAmount,
      ),
    );

    // 4. Update the amounts
    creditor.amount -= paymentAmount;
    debtor.amount -= paymentAmount;

    // 5. Move pointers if a balance is settled
    if (creditor.amount < 0.01) i++;
    if (debtor.amount < 0.01) j++;
  }

  return settlements;
}
