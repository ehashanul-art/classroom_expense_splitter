import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../models/member.dart';
import '../../models/expense.dart';

class AddPaymentScreen extends StatefulWidget {
  final String groupId;
  const AddPaymentScreen({super.key, required this.groupId});

  @override
  State<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends State<AddPaymentScreen> {
  final _amountCtl = TextEditingController();
  String? _payerEmail; // Who paid
  String? _receiverEmail; // Who received
  bool _saving = false;

  Future<void> _savePayment(List<MemberModel> members) async {
    final fs = context.read<FirestoreService>();
    final amount = double.tryParse(_amountCtl.text.trim()) ?? 0.0;

    if (amount <= 0 || _payerEmail == null || _receiverEmail == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    if (_payerEmail == _receiverEmail) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payer and receiver cannot be the same')),
      );
      return;
    }

    setState(() => _saving = true);

    // Find the names for the title
    final payerName = members.firstWhere((m) => m.id == _payerEmail).name;
    final receiverName = members.firstWhere((m) => m.id == _receiverEmail).name;

    // Create a special "ExpenseModel" for this payment
    final payment = ExpenseModel(
      id: '', // Firestore will generate
      title: 'Payment: $payerName to $receiverName',
      amount: amount,
      paidById: _payerEmail!, // The person who paid
      participantIds: [_receiverEmail!], // ONLY the receiver is a participant
      date: DateTime.now(),
      note: 'Settlement.',
    );

    try {
      await fs.addExpense(widget.groupId, payment);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _amountCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settle Up'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: fs.streamGroupMembers(widget.groupId),
        builder: (ctx, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final members =
          snap.data!.docs.map((d) => MemberModel.fromDoc(d)).toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  value: _payerEmail,
                  decoration: const InputDecoration(
                    labelText: 'Who paid?',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  hint: const Text('Select Payer'),
                  items: members.map((m) {
                    return DropdownMenuItem(value: m.id, child: Text(m.name));
                  }).toList(),
                  onChanged: (v) => setState(() => _payerEmail = v),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _receiverEmail,
                  decoration: const InputDecoration(
                    labelText: 'To whom?',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  hint: const Text('Select Receiver'),
                  items: members.map((m) {
                    return DropdownMenuItem(value: m.id, child: Text(m.name));
                  }).toList(),
                  onChanged: (v) => setState(() => _receiverEmail = v),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _amountCtl,
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: _saving ? null : () => _savePayment(members),
                  child: _saving
                      ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  )
                      : const Text('Save Payment'),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}