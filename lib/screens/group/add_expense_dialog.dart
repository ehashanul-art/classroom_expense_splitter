// lib/screens/group/add_expense_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';
import '../../models/member.dart';
import '../../models/expense.dart'; // Import your model
import 'package:intl/intl.dart';

class AddExpenseScreen extends StatefulWidget {
  final String groupId;
  const AddExpenseScreen({super.key, required this.groupId});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _titleCtl = TextEditingController();
  final _amountCtl = TextEditingController();
  final _noteCtl = TextEditingController();
  DateTime _date = DateTime.now();
  String? _paidById;
  final Set<String> _selectedParticipants = {};
  bool _saving = false;

  Future<void> _save() async {
    // Get FirestoreService from Provider
    final fs = context.read<FirestoreService>();

    final title = _titleCtl.text.trim();
    final amount = double.tryParse(_amountCtl.text.trim()) ?? 0.0;

    if (title.isEmpty ||
        amount <= 0 ||
        _paidById == null ||
        _selectedParticipants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }
    setState(() => _saving = true);

    // Create an ExpenseModel
    final newExpense = ExpenseModel(
      id: '', // Firestore will generate this
      title: title,
      amount: amount,
      paidById: _paidById!,
      participantIds: _selectedParticipants.toList(),
      date: _date,
      note: _noteCtl.text.trim(),
    );

    try {
      // Pass the model to the service
      await fs.addExpense(widget.groupId, newExpense);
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
    _titleCtl.dispose();
    _amountCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get FirestoreService here for the StreamBuilder
    final fs = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Expense'),
        centerTitle: true, // Apply design
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0), // Consistent padding
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleCtl,
              decoration: const InputDecoration(
                labelText: 'Title',
                prefixIcon: Icon(Icons.title),
              ),
              textCapitalization: TextCapitalization.sentences,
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
            const SizedBox(height: 16),

            // This StreamBuilder fetches members for the dropdown and chips
            StreamBuilder<QuerySnapshot>(
              stream: fs.streamGroupMembers(widget.groupId),
              builder: (ctx, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final members =
                snap.data!.docs.map((d) => MemberModel.fromDoc(d)).toList();

                if (members.isEmpty) {
                  return const Text('Add members to the group first');
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // "Paid by" Dropdown
                    DropdownButtonFormField<String>(
                      value: _paidById,
                      // The dropdown will be styled by the theme
                      decoration: const InputDecoration(
                        labelText: 'Paid by',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      hint: const Text('Select who paid'),
                      items: members.map((m) {
                        return DropdownMenuItem(value: m.id, child: Text(m.name));
                      }).toList(),
                      onChanged: (v) => setState(() => _paidById = v),
                    ),
                    const SizedBox(height: 20),

                    // "Participants" Chips
                    Text(
                      'Participants',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 4.0,
                      children: members.map((m) {
                        final selected = _selectedParticipants.contains(m.id);
                        return FilterChip(
                          label: Text(m.name),
                          selected: selected,
                          onSelected: (on) {
                            setState(() {
                              if (on) {
                                _selectedParticipants.add(m.id);
                              } else {
                                _selectedParticipants.remove(m.id);
                              }
                            });
                          },
                          selectedColor: Theme.of(context).colorScheme.primaryContainer,
                          checkmarkColor: Theme.of(context).colorScheme.primary,
                        );
                      }).toList(),
                    )
                  ],
                );
              },
            ),
            const SizedBox(height: 20),

            // Date Picker
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined, color: Colors.grey),
                const SizedBox(width: 12),
                Text(
                  'Date: ${DateFormat.yMMMd().format(_date)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton(
                  onPressed: () async {
                    final dt = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (dt != null) setState(() => _date = dt);
                  },
                  child: const Text('Change'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Note Field
            TextField(
              controller: _noteCtl,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                prefixIcon: Icon(Icons.note_outlined),
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 30),

            // Save Button
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              )
                  : const Text('Save'),
            )
          ],
        ),
      ),
    );
  }
}