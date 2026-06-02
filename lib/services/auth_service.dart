import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;

  void setUser(AppUser user) {
    _currentUser = user;
    notifyListeners();
  }

  Future<AppUser?> getCurrentUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return AppUser.fromFirestore(doc);
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    }
    return null;
  }

  Future<void> registerTraveler({
    required String name,
    required String email,
    required String password,
    required String nationality,
    required String dietaryPreference,
  }) async {
    UserCredential cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (cred.user != null) {
      await _firestore.collection('users').doc(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'name': name,
        'email': email,
        'nationality': nationality,
        'dietaryPreference': dietaryPreference,
        'role': 'traveler',
        'isSuspended': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Fetch and set the user in state immediately
      _currentUser = await getCurrentUserProfile(cred.user!.uid);
      notifyListeners();
    }
  }

  Future<void> registerBusiness({
    required String ownerName,
    required String businessName,
    required String businessType,
    required String state,
    required String email,
    required String password,
  }) async {
    UserCredential cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (cred.user != null) {
      String uid = cred.user!.uid;

      // Create owner user doc
      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'name': ownerName,
        'email': email,
        'role': 'business_owner',
        'isSuspended': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Create business doc
      await _firestore.collection('businesses').add({
        'ownerId': uid,
        'businessName': businessName,
        'businessType': businessType,
        'state': state,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Fetch and set the user in state immediately
      _currentUser = await getCurrentUserProfile(uid);
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> logout() async {
    await _auth.signOut();
    _currentUser = null;
    notifyListeners();
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> updateTravelerProfile(
    String name,
    String nationality,
    String dietaryPreference,
  ) async {
    if (_currentUser == null) return;

    await _firestore.collection('users').doc(_currentUser!.uid).update({
      'name': name,
      'nationality': nationality,
      'dietaryPreference': dietaryPreference,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Fetch and update local model
    _currentUser = await getCurrentUserProfile(_currentUser!.uid);
    notifyListeners();
  }
}
