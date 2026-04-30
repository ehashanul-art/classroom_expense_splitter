import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/expense.dart';
import '../models/member.dart';
import '../models/user_model.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // --- USER FUNCTIONS ---

  Future<void> createUserDocument(UserModel user) {
    return _db.collection('users').doc(user.id).set(user.toMap());
  }

  Stream<QuerySnapshot> getUsersStream(List<String> emails) {
    if (emails.isEmpty) {
      return Stream.empty();
    }
    return _db.collection('users').where('email', whereIn: emails).snapshots();
  }

  Future<void> updateUserBkash(String uid, String number) {
    return _db.collection('users').doc(uid).update({
      'bkashNumber': number,
    });
  }

  // --- GROUP FUNCTIONS ---

  Future<DocumentReference> createGroup(String name, String createdByUid) async {
    final userDoc = await _db.collection('users').doc(createdByUid).get();
    if (!userDoc.exists) {
      throw Exception('Creator user document not found. Cannot create group.');
    }
    final userData = userDoc.data() as Map<String, dynamic>;
    final creatorEmail = userData['email'];
    if (creatorEmail == null) {
      throw Exception('Creator user has no email. Cannot create group.');
    }

    // 1. ADD lastSeen field
    final creatorAsMember = MemberModel(
      id: creatorEmail,
      name: userData['name'] ?? 'Creator',
      email: creatorEmail,
      lastSeen: Timestamp.now(), // <-- UPDATE
    );

    final groupDocRef = _db.collection('groups').doc();
    final batch = _db.batch();

    batch.set(groupDocRef, {
      'name': name,
      'createdBy': createdByUid,
      'createdAt': FieldValue.serverTimestamp(),
      'members': [creatorEmail],
    });

    final memberDocRef = groupDocRef.collection('members').doc(creatorEmail);
    // 2. This toMap() now includes the lastSeen field
    batch.set(memberDocRef, creatorAsMember.toMap()); // <-- UPDATED

    await batch.commit();
    return groupDocRef;
  }

  Future<void> addMember(String groupId, String name, String email) async {
    // 1. ADD lastSeen field
    final newMember = MemberModel(
      id: email,
      name: name,
      email: email,
      lastSeen: Timestamp.now(), // <-- UPDATE
    );

    final batch = _db.batch();

    final memberDocRef =
    _db.collection('groups').doc(groupId).collection('members').doc(email);
    // 2. This toMap() now includes the lastSeen field
    batch.set(memberDocRef, newMember.toMap()); // <-- UPDATED

    batch.update(_db.collection('groups').doc(groupId), {
      'members': FieldValue.arrayUnion([email]),
    });

    await batch.commit();
  }

  Future<void> joinGroup(String groupId, String userId) async {
    final groupDocRef = _db.collection('groups').doc(groupId);
    final groupSnap = await groupDocRef.get();

    if (!groupSnap.exists) {
      throw Exception('Group not found. Please check the ID.');
    }

    final userDoc = await _db.collection('users').doc(userId).get();
    if (!userDoc.exists) {
      throw Exception('Your user profile was not found.');
    }

    final userData = userDoc.data() as Map<String, dynamic>;
    final userEmail = userData['email'];

    if (userEmail == null) {
      throw Exception('Your user profile is missing an email.');
    }

    // 1. ADD lastSeen field
    final newMember = MemberModel(
      id: userEmail,
      name: userData['name'] ?? 'No Name',
      email: userEmail,
      lastSeen: Timestamp.now(), // <-- UPDATE
    );

    final batch = _db.batch();

    batch.update(groupDocRef, {
      'members': FieldValue.arrayUnion([userEmail]),
    });

    final memberDocRef = groupDocRef.collection('members').doc(userEmail);
    // 2. This toMap() now includes the lastSeen field
    batch.set(memberDocRef, newMember.toMap()); // <-- UPDATED

    await batch.commit();
  }

  // --- EXPENSE & ACTIVITY FUNCTIONS ---

  Future<void> _logActivity(
      String groupId, String text, String userEmail, WriteBatch batch) {
    final activityRef =
    _db.collection('groups').doc(groupId).collection('activity').doc();
    batch.set(activityRef, {
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
      'createdByEmail': userEmail,
    });
    return Future.value();
  }

  Future<void> addExpense(String groupId, ExpenseModel expense) {
    final batch = _db.batch();

    final expenseRef =
    _db.collection('groups').doc(groupId).collection('expenses').doc();
    batch.set(expenseRef, expense.toMap());

    final activityText =
        'added "${expense.title}" (৳ ${expense.amount.toStringAsFixed(2)})';
    _logActivity(groupId, activityText, expense.paidById, batch);

    return batch.commit();
  }

  Future<void> addPayment(String groupId, ExpenseModel payment,
      String payerName, String receiverName) async {
    final batch = _db.batch();

    final paymentRef =
    _db.collection('groups').doc(groupId).collection('expenses').doc();
    batch.set(paymentRef, payment.toMap());

    final activityText =
        'paid $receiverName (৳ ${payment.amount.toStringAsFixed(2)})';
    _logActivity(groupId, activityText, payment.paidById, batch);

    return batch.commit();
  }

  // --- STREAM FUNCTIONS ---

  // --- NEW FUNCTION ---
  // Gets a single member's document from a group
  Stream<DocumentSnapshot> streamCurrentUserMemberDoc(
      String groupId, String userEmail) {
    return _db
        .collection('groups')
        .doc(groupId)
        .collection('members')
        .doc(userEmail)
        .snapshots();
  }

  // --- NEW FUNCTION ---
  // Updates the lastSeen timestamp for a user in a specific group
  Future<void> updateLastSeen(String groupId, String userEmail) {
    return _db
        .collection('groups')
        .doc(groupId)
        .collection('members')
        .doc(userEmail)
        .update({
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> streamAllGroups() {
    return _db
        .collection('groups')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> streamGroups(String userEmail) {
    if (userEmail.isEmpty) {
      return Stream.empty();
    }
    return _db
        .collection('groups')
        .where('members', arrayContains: userEmail)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> streamGroupMembers(String groupId) {
    return _db
        .collection('groups')
        .doc(groupId)
        .collection('members')
        .snapshots();
  }

  Stream<QuerySnapshot> streamGroupExpenses(String groupId) {
    return _db
        .collection('groups')
        .doc(groupId)
        .collection('expenses')
        .orderBy('date', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot> streamGroupActivity(String groupId) {
    return _db
        .collection('groups')
        .doc(groupId)
        .collection('activity')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots();
  }
}