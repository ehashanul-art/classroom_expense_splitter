import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityModel {
  final String id;
  final String text;
  final DateTime timestamp;
  final String createdByEmail; // Email of user who did the action

  ActivityModel({
    required this.id,
    required this.text,
    required this.timestamp,
    required this.createdByEmail,
  });

  Map<String, dynamic> toMap() => {
    'text': text,
    'timestamp': Timestamp.fromDate(timestamp),
    'createdByEmail': createdByEmail,
  };

  factory ActivityModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ActivityModel(
      id: doc.id,
      text: d['text'] ?? '',
      timestamp: (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdByEmail: d['createdByEmail'] ?? '',
    );
  }
}