import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/firestore_service.dart';
import 'package:classroom_expense_splitter/models/group.dart';
import '../group/add_group_screen.dart';
import '../group/group_detail_screen.dart';
import 'join_group_dialog.dart';
import 'package:intl/intl.dart';

class GroupListScreen extends StatelessWidget {
  final String currentUserId;
  const GroupListScreen({super.key, required this.currentUserId});

  void _showJoinGroupDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => JoinGroupDialog(currentUserId: currentUserId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    final String currentUserEmail = context.watch<User?>()?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Groups'),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.group_add_outlined, color: Color(0xFF4E6AF3)),
            ),
            tooltip: 'Join Group',
            onPressed: () => _showJoinGroupDialog(context),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: fs.streamGroups(currentUserEmail),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.savings_outlined, size: 80, color: Colors.blue.shade100),
                    const SizedBox(height: 24),
                    const Text('No groups yet',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black54)
                    ),
                    const SizedBox(height: 8),
                    const Text('Create or join a group to start splitting expenses.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey)
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => AddGroupScreen(createdBy: currentUserId)),
                      ),
                      child: const Text('Create New Group'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20.0),
            itemCount: docs.length,
            itemBuilder: (ctx, i) {
              final group = GroupModel.fromDoc(docs[i]);
              final dateStr = DateFormat.yMMMd().format(group.createdAt);

              // --- CUSTOM CARD DESIGN ---
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => GroupDetailScreen(
                              groupId: group.id, groupName: group.name)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          // Custom Avatar Box
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: const Color(0xFF4E6AF3).withOpacity(0.1), // Light blue bg
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Center(
                              child: Text(
                                group.name.isNotEmpty ? group.name[0].toUpperCase() : 'G',
                                style: const TextStyle(
                                  color: Color(0xFF4E6AF3), // Electric blue text
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Text Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  group.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Created $dateStr',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade500,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Arrow Icon
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.arrow_forward_ios_rounded,
                                size: 16, color: Colors.grey.shade400),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add, size: 32),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => AddGroupScreen(createdBy: currentUserId)),
        ),
      ),
    );
  }
}