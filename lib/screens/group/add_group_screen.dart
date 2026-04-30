// lib/screens/group/add_group_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';

class AddGroupScreen extends StatefulWidget {
  final String createdBy;
  const AddGroupScreen({super.key, required this.createdBy});

  @override
  State<AddGroupScreen> createState() => _AddGroupScreenState();
}

class _AddGroupScreenState extends State<AddGroupScreen> {
  final _nameCtl = TextEditingController();
  bool _loading = false;

  Future<void> _create() async {
    // Get FirestoreService from Provider
    final fs = context.read<FirestoreService>();

    final name = _nameCtl.text.trim();
    final createdBy = widget.createdBy.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a group name')),
      );
      return;
    }
    if (createdBy.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: createdBy UID is empty.')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final docRef = await fs.createGroup(name, createdBy);
      debugPrint('Group created: ${docRef.id}');
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      debugPrint('createGroup error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating group: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _nameCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Group'),
        centerTitle: true, // Apply design
      ),
      // Use SingleChildScrollView for forms
      body: SingleChildScrollView(
        // Use consistent padding
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            TextField(
              controller: _nameCtl,
              decoration: const InputDecoration(
                labelText: 'Group name',
                prefixIcon: Icon(Icons.group_add_outlined),
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _loading ? null : _create,
              // Button theme from main.dart handles style and width
              child: _loading
                  ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                ),
              )
                  : const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}