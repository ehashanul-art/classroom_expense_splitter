import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id; // This will be the Firebase Auth UID
  final String name;
  final String email;
  final String? bkashNumber; // <-- ADD THIS LINE

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.bkashNumber, // <-- ADD THIS LINE
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'bkashNumber': bkashNumber, // <-- ADD THIS LINE
  };

  factory UserModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      name: d['name'] ?? '',
      email: d['email'] ?? '',
      bkashNumber: d['bkashNumber'], // <-- ADD THIS LINE
    );
  }
}
