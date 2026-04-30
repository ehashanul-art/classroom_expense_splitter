import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // <-- IMPORT AUTH
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/firestore_service.dart';
import '../../models/activity_model.dart';

// --- CONVERT TO STATEFUL WIDGET ---
class ActivityLogScreen extends StatefulWidget {
  final String groupId;
  const ActivityLogScreen({super.key, required this.groupId});

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {

  @override
  void initState() {
    super.initState();
    // Mark notifications as "seen" when this screen opens
    _markAsSeen();
  }

  void _markAsSeen() {
    // We can read from Provider in initState with listen: false
    final userEmail = context.read<User?>()?.email;
    final fs = context.read<FirestoreService>();
    if (userEmail != null) {
      fs.updateLastSeen(widget.groupId, userEmail);
    }
  }

  @override
  Widget build(BuildContext context) {
    // We can read from Provider here since build() runs after initState
    final fs = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Activity'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: fs.streamGroupMembers(widget.groupId),
        builder: (context, memberSnap) {
          if (!memberSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final memberMap = {
            for (var doc in memberSnap.data!.docs)
              (doc.data() as Map)['email']: (doc.data() as Map)['name']
          };

          return StreamBuilder<QuerySnapshot>(
            stream: fs.streamGroupActivity(widget.groupId), // Use widget.groupId
            builder: (context, activitySnap) {
              if (!activitySnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final activities = activitySnap.data!.docs
                  .map((d) => ActivityModel.fromDoc(d))
                  .toList();

              if (activities.isEmpty) {
                return const Center(
                  child: Text('No activity yet.'),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(8.0),
                itemCount: activities.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final activity = activities[index];
                  final userName =
                      memberMap[activity.createdByEmail] ?? 'Someone';
                  final dateStr =
                  DateFormat.yMMMd().add_jm().format(activity.timestamp);

                  return ListTile(
                    leading: const Icon(Icons.notifications_none),
                    title: Text.rich(
                      TextSpan(
                        style: const TextStyle(fontSize: 15),
                        children: [
                          TextSpan(
                            text: '$userName ',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(
                            text: activity.text,
                            style: const TextStyle(color: Colors.black87),
                          ),
                        ],
                      ),
                    ),
                    subtitle: Text(dateStr),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}