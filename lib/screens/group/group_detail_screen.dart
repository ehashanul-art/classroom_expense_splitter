import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../services/firestore_service.dart';
import '../../models/member.dart';
import '../../models/expense.dart';
import '../../widgets/member_chip.dart';
import '../../widgets/expense_tile.dart';
import '../../utils/balance_util.dart';
import 'add_member_dialog.dart';
import 'add_expense_dialog.dart';
import 'add_payment_screen.dart';
import '../report/summary_report_screen.dart';
import '../../widgets/notification_icon_widget.dart';

class GroupDetailScreen extends StatelessWidget {
  final String groupId;
  final String groupName;
  const GroupDetailScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    final currentUserEmail = context.watch<User?>()?.email;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F7FA),
        title: Text(groupName),
        centerTitle: true,
        actions: [
          NotificationIcon(groupId: groupId),
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded),
            tooltip: 'View Summary',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SummaryReportScreen(
                  groupId: groupId,
                  groupName: groupName,
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (s) {
              if (s == 'share') {
                Clipboard.setData(ClipboardData(text: groupId));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Group ID copied!')),
                );
              }
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem(value: 'share', child: Text('Copy Group ID')),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: fs.streamGroupMembers(groupId),
        builder: (ctx, memSnap) {
          if (memSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!memSnap.hasData || memSnap.data!.docs.isEmpty) {
            return _buildEmptyMembers(context, groupId);
          }

          final members =
          memSnap.data!.docs.map((d) => MemberModel.fromDoc(d)).toList();
          final memberMap = {for (var m in members) m.id: m};

          return StreamBuilder<QuerySnapshot>(
            stream: fs.streamGroupExpenses(groupId),
            builder: (ctx2, expSnap) {
              final bool expensesLoading =
                  expSnap.connectionState == ConnectionState.waiting;

              final expenses = (expSnap.data?.docs ?? [])
                  .map((d) => ExpenseModel.fromDoc(d))
                  .toList();

              final balances = calculateBalances(expenses, members);
              final currentUserBalance = balances[currentUserEmail] ?? 0.0;
              final totalSpent = expenses.fold(0.0, (p, e) => p + e.amount);

              // --- USE CUSTOM SCROLL VIEW FOR FULL PAGE SCROLL ---
              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // 1. Top Section (Members, Balance Card, Title)
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Horizontal Members List
                        _buildMembersList(context, groupId, members),

                        // Hero Balance Card
                        if (currentUserEmail != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20.0),
                            child: _buildModernBalanceCard(
                                currentUserBalance, totalSpent),
                          ),

                        const SizedBox(height: 24),

                        // "Transactions" Title
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Transactions',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                '${expenses.length} items',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),

                  // 2. Expenses List (Slivers)
                  if (expensesLoading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else if (expenses.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(40.0),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Icons.receipt_long_rounded,
                                  size: 60, color: Colors.grey),
                              SizedBox(height: 16),
                              Text('No expenses yet',
                                  style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                              (context, i) {
                            final expense = expenses[i];
                            final payerName =
                                memberMap[expense.paidById]?.name ?? 'Unknown';

                            // Custom container for the ExpenseTile to add shadow/radius
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ExpenseTile(
                                  expense: expense, payerName: payerName),
                            );
                          },
                          childCount: expenses.length,
                        ),
                      ),
                    ),

                  // Bottom padding for FAB
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.extended(
            heroTag: 'settle_up_btn',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddPaymentScreen(groupId: groupId),
                ),
              );
            },
            label: const Text('Settle',
                style: TextStyle(fontWeight: FontWeight.bold)),
            icon: const Icon(Icons.check_circle_outline),
            backgroundColor: const Color(0xFF4E6AF3),
            elevation: 4,
          ),
          const SizedBox(height: 16),
          FloatingActionButton.large(
            heroTag: 'add_expense_btn',
            child: const Icon(Icons.add, size: 36),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddExpenseScreen(groupId: groupId),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernBalanceCard(double balance, double totalSpent) {
    final bool isOwed = balance < 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4E6AF3), Color(0xFF3D5AFE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4E6AF3).withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Balance',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '৳ ${balance.abs().toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isOwed ? 'You Owe' : 'You Get',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.pie_chart_outline,
                    color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Group Spend',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  Text(
                    '৳ ${totalSpent.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMembersList(
      BuildContext context, String groupId, List<MemberModel> members) {
    return SizedBox(
      height: 130,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        scrollDirection: Axis.horizontal,
        itemCount: members.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          if (i == 0) {
            return _buildAddMemberButton(context, groupId);
          }
          return MemberChip(member: members[i - 1]);
        },
      ),
    );
  }

  Widget _buildAddMemberButton(BuildContext context, String groupId) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AddMemberScreen(groupId: groupId)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(color: Colors.grey.shade200, width: 1),
            ),
            child: const Icon(Icons.add, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          const SizedBox(
            width: 70,
            child: Text(
              'Add',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey),
              maxLines: 1,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyMembers(BuildContext context, String groupId) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.groups_rounded, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text(
            'No members yet',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.person_add),
            label: const Text('Add Member'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddMemberScreen(groupId: groupId),
              ),
            ),
          ),
        ],
      ),
    );
  }
}