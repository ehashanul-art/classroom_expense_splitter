// lib/screens/home/join_group_dialog.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/firestore_service.dart';

class JoinGroupDialog extends StatefulWidget {
  final String currentUserId;
  const JoinGroupDialog({super.key, required this.currentUserId});

  @override
  State<JoinGroupDialog> createState() => _JoinGroupDialogState();
}

class _JoinGroupDialogState extends State<JoinGroupDialog> {
  final _idCtl = TextEditingController();
  bool _loading = false;
  String? _errorText;

  Future<void> _join() async {
    final fs = context.read<FirestoreService>();
    final groupId = _idCtl.text.trim();

    if (groupId.isEmpty) {
      setState(() {
        _errorText = 'Please enter a Group ID';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorText = null;
    });

    try {
      await fs.joinGroup(groupId, widget.currentUserId);
      if (!mounted) return;
      // Close the dialog on success
      Navigator.pop(context, true);
    } catch (e) {
      setState(() {
        _errorText = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _idCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Join Group'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Paste the Group ID below to join an existing group.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _idCtl,
            decoration: InputDecoration(
              labelText: 'Group ID',
              prefixIcon: const Icon(Icons.group),
              errorText: _errorText,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _loading ? null : _join,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Colors.white,
          ),
          child: _loading
              ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2,
            ),
          )
              : const Text('Join'),
        ),
      ],
    );
  }
}