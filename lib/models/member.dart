import 'package:cloud_firestore/cloud_firestore.dart';

class MemberModel {
  final String id;
  final String name;
  final String email;
  final Timestamp? lastSeen; // This field is for notification tracking

  MemberModel({
    required this.id,
    required this.name,
    required this.email,
    this.lastSeen, // <-- Added to the constructor
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'lastSeen': lastSeen, // <-- Added to the map
  };

  factory MemberModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return MemberModel(
      id: doc.id,
      name: d['name'] ?? '',
      email: d['email'] ?? '',
      lastSeen: d['lastSeen'] as Timestamp?, // <-- Added from the factory
    );
  }
}
