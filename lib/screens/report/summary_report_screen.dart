import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../models/member.dart';
import '../../models/expense.dart';
import '../../models/user_model.dart';
import '../../models/settlement_model.dart'; // <-- IMPORT NEW MODEL
import '../../utils/balance_util.dart';
import '../../utils/settlement_util.dart'; // <-- IMPORT NEW UTIL

class SummaryReportScreen extends StatelessWidget {
  final String groupId;
  final String groupName;
  const SummaryReportScreen(
      {super.key, required this.groupId, required this.groupName});

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(
        title: Text('$groupName — Summary'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: fs.streamGroupMembers(groupId),
        builder: (ctx, memSnap) {
          if (memSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!memSnap.hasData || memSnap.data!.docs.isEmpty) {
            return const Center(child: Text('No members in this group.'));
          }

          final members =
          memSnap.data!.docs.map((d) => MemberModel.fromDoc(d)).toList();
          final memberEmails = members.map((m) => m.email).toList();

          return StreamBuilder<QuerySnapshot>(
            stream: fs.streamGroupExpenses(groupId),
            builder: (ctx2, expSnap) {
              if (expSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final expenses = (expSnap.data?.docs ?? [])
                  .map((d) => ExpenseModel.fromDoc(d))
                  .toList();

              // --- CALCULATE BALANCES AND SETTLEMENTS ---
              final balances = calculateBalances(expenses, members);
              final settlements = calculateSettlements(balances, members);
              // --- END OF CALCULATIONS ---

              return StreamBuilder<QuerySnapshot>(
                stream: fs.getUsersStream(memberEmails),
                builder: (ctx3, userSnap) {
                  if (userSnap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final userDetailsMap = {
                    for (var doc in userSnap.data?.docs ?? [])
                      (doc.data() as Map)['email']:
                      UserModel.fromDoc(doc).bkashNumber
                  };

                  // --- BUILD THE NEW UI ---
                  return ListView(
                    padding: const EdgeInsets.all(16.0),
                    children: [
                      // --- SECTION 1: "HOW TO SETTLE" ---
                      _buildSectionTitle(context, 'How to Settle'),
                      if (settlements.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20.0),
                          child: Center(
                            child: Text(
                              'All debts are settled!',
                              style: TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                      ...settlements.map((txn) {
                        final bkashNumber = userDetailsMap[txn.toEmail];
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            title: Text(
                              '${txn.fromName} pays ${txn.toName}',
                              style:
                              const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            subtitle: Text(
                              'Amount: ৳ ${txn.amount.toStringAsFixed(2)}',
                            ),
                            trailing: IconButton(
                              icon: Icon(Icons.payment,
                                  color: Theme.of(context).primaryColor),
                              tooltip: 'Pay ${txn.toName}',
                              onPressed: () {
                                // We re-use the bKash dialog
                                _showPayDialog(context, txn.toName, txn.amount,
                                    bkashNumber);
                              },
                            ),
                          ),
                        );
                      }),

                      const Divider(height: 40),

                      // --- SECTION 2: "FINAL BALANCES" ---
                      _buildSectionTitle(context, 'Final Balances'),
                      ...members.map((member) {
                        final balance = balances[member.id] ?? 0.0;
                        final color = balance.abs() < 0.01
                            ? Colors.grey
                            : balance > 0
                            ? Colors.green
                            : Colors.red;
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          elevation: 0,
                          color: Colors.grey.shade100,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.grey.shade300,
                              child: Text(member.name.isNotEmpty
                                  ? member.name[0]
                                  : '?'),
                            ),
                            title: Text(member.name),
                            trailing: Text(
                              '৳ ${balance.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  // Helper for section titles
  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  // Re-used bKash payment dialog
  void _showPayDialog(BuildContext context, String toName, double amount,
      String? bkashNumber) {
    final bool hasNumber = bkashNumber != null && bkashNumber.isNotEmpty;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Pay $toName'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'You need to pay:',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                '৳ ${amount.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Divider(height: 24),
              if (hasNumber) ...[
                Text(
                  '$toName\'s bKash Number:',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  bkashNumber,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ] else ...[
                Text(
                  '$toName has not added their bKash number to their profile yet.',
                  style: const TextStyle(color: Colors.red),
                )
              ]
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            if (hasNumber)
              ElevatedButton.icon(
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy Number'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: bkashNumber));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('bKash number copied!')),
                  );
                  Navigator.pop(ctx);
                },
              ),
          ],
        );
      },
    );
  }
}