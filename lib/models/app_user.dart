import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String? nationality;
  final String? dietaryPreference;
  final bool isSuspended;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.nationality,
    this.dietaryPreference,
    this.isSuspended = false,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) {
      throw Exception("Document data was null");
    }

    return AppUser(
      uid: data['uid'] ?? doc.id,
      name: data['name'] ?? 'Unknown',
      email: data['email'] ?? '',
      role: data['role'] ?? 'traveler',
      nationality: data['nationality'],
      dietaryPreference: data['dietaryPreference'],
      isSuspended: data['isSuspended'] ?? false,
    );
  }
}
