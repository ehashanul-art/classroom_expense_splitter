import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/activity_model.dart';
import '../models/member.dart';
import '../services/firestore_service.dart';
import '../screens/group/activity_log_screen.dart';

class NotificationIcon extends StatelessWidget {
  final String groupId;
  const NotificationIcon({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    final fs = context.read<FirestoreService>();
    final userEmail = context.watch<User?>()?.email;

    if (userEmail == null) {
      return const Icon(Icons.notifications_outlined); // Fallback
    }

    return StreamBuilder<DocumentSnapshot>(
      // 1. Get the user's member document to find their lastSeen time
      stream: fs.streamCurrentUserMemberDoc(groupId, userEmail),
      builder: (context, memberSnap) {
        if (!memberSnap.hasData) {
          return const Icon(Icons.notifications_outlined);
        }

        final memberData =
        MemberModel.fromDoc(memberSnap.data as DocumentSnapshot);
        final lastSeen = memberData.lastSeen ?? Timestamp.now();

        // 2. Get all group activity
        return StreamBuilder<QuerySnapshot>(
          stream: fs.streamGroupActivity(groupId),
          builder: (context, activitySnap) {
            if (!activitySnap.hasData) {
              return const Icon(Icons.notifications_outlined);
            }

            final activities = activitySnap.data!.docs
                .map((d) => ActivityModel.fromDoc(d))
                .toList();

            // 3. Check for any activity *after* the lastSeen time
            final hasNewNotifications = activities
                .any((a) => a.timestamp.millisecondsSinceEpoch > lastSeen.millisecondsSinceEpoch);

            // 4. Build the Stack to show the dot
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  tooltip: 'View Activity',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ActivityLogScreen(groupId: groupId),
                      ),
                    );
                  },
                ),
                if (hasNewNotifications)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 12,
                        minHeight: 12,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}