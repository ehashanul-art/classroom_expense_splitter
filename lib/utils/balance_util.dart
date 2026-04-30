import '../models/expense.dart';
import '../models/member.dart';

Map<String, double> calculateBalances(
    List<ExpenseModel> expenses, List<MemberModel> members) {

  // Initialize all balances to 0.0, using email (m.id) as the key
  final balances = {for (var m in members) m.id: 0.0};

  for (final e in expenses) {
    if (e.participantIds.isEmpty || e.amount <= 0) continue;

    // 1. Credit the full amount to the person who paid
    // Use .update for safety, in case the payer isn't in the member list
    balances.update(e.paidById, (value) => value + e.amount,
        ifAbsent: () => e.amount);

    // 2. Debit the share from all participants
    final perHead = e.amount / e.participantIds.length;
    for (final pid in e.participantIds) {
      balances.update(pid, (value) => value - perHead,
          ifAbsent: () => -perHead);
    }
  }
  return balances;
}