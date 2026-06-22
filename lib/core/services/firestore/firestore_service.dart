import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> createUserDocument({
    required String uid,
    required String email,
    String role = 'customer',
    String name = '',
    String phone = '',
  }) async {
    await _db.collection('users').doc(uid).set({
      'name': name,
      'email': email,
      'role': role,
      'phone': phone,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}