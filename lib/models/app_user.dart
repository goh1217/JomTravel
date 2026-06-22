import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role;
  final String? nationality;
  final String? dietaryPreference;
  final bool isSuspended;
  final String? hometown;
  final String? budget;
  final String? pace;
  final List<String>? interests;

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.nationality,
    this.dietaryPreference,
    this.isSuspended = false,
    this.hometown,
    this.budget,
    this.pace,
    this.interests,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) {
      throw Exception("Document data was null");
    }

    final String? rawBudget = data['budget']?.toString();
    final String? budgetVal = rawBudget == null
        ? null
        : (['budget', 'moderate', 'luxury'].contains(rawBudget.toLowerCase())
            ? rawBudget.toLowerCase()
            : 'moderate');

    final String? rawPace = data['pace']?.toString();
    final String? paceVal = rawPace == null
        ? null
        : (['relaxed', 'balanced', 'packed'].contains(rawPace.toLowerCase())
            ? rawPace.toLowerCase()
            : 'balanced');

    List<String>? interestsList;
    if (data['interests'] is List) {
      interestsList = (data['interests'] as List)
          .map((e) => e.toString())
          .toList();
    } else if (data['interests'] is String) {
      final str = data['interests'] as String;
      if (str.isNotEmpty) {
        interestsList = str.split(',').map((e) => e.trim()).toList();
      }
    }

    return AppUser(
      uid: data['uid'] ?? doc.id,
      name: data['name'] ?? 'Unknown',
      email: data['email'] ?? '',
      role: data['role'] ?? 'traveler',
      nationality: data['nationality'],
      dietaryPreference: data['dietaryPreference'],
      isSuspended: data['isSuspended'] ?? false,
      hometown: data['hometown']?.toString(),
      budget: budgetVal,
      pace: paceVal,
      interests: interestsList,
    );
  }
}
