import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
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

      // Create owner user doc. Business details from the sign-up form are kept
      // here for reference; actual *listings* are created later from the
      // dashboard (one owner can publish many places, each approved
      // individually), so we no longer auto-create a skeletal businesses doc.
      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'name': ownerName,
        'email': email,
        'role': 'business_owner',
        'businessName': businessName,
        'businessType': businessType,
        'state': state,
        'isSuspended': false,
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
    String dietaryPreference, {
    String? hometown,
    String? budget,
    String? pace,
    List<String>? interests,
  }) async {
    if (_currentUser == null) return;

    final updateData = <String, dynamic>{
      'name': name,
      'nationality': nationality,
      'dietaryPreference': dietaryPreference,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (hometown != null) updateData['hometown'] = hometown;
    if (budget != null) updateData['budget'] = budget;
    if (pace != null) updateData['pace'] = pace;
    if (interests != null) updateData['interests'] = interests;

    await _firestore.collection('users').doc(_currentUser!.uid).update(updateData);

    // Fetch and update local model
    _currentUser = await getCurrentUserProfile(_currentUser!.uid);
    notifyListeners();
  }

  // ── Admin CRUD ─────────────────────────────────────────────────────────────
  // Centralised user-management logic used by the admin "Manage Users" console.
  // Reads are done directly via Firestore streams in the UI; create / update /
  // delete go through these helpers so the side-effects stay in one place.

  /// Create a brand-new user (Auth credential + Firestore profile) as an admin.
  ///
  /// Firebase Auth signs in whichever account last called
  /// `createUserWithEmailAndPassword`, so doing this on the primary app would
  /// silently swap the admin out for the freshly-created user. To avoid that we
  /// spin up a throwaway secondary [FirebaseApp], create the account there, then
  /// tear it down — the admin's own session is never touched.
  Future<void> adminCreateUser({
    required String name,
    required String email,
    required String password,
    required String role,
    String? nationality,
    String? dietaryPreference,
  }) async {
    final secondaryApp = await Firebase.initializeApp(
      name: 'adminUserProvision',
      options: Firebase.app().options,
    );
    try {
      final cred = await FirebaseAuth.instanceFor(app: secondaryApp)
          .createUserWithEmailAndPassword(email: email, password: password);
      final uid = cred.user!.uid;

      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'name': name,
        'email': email,
        'role': role,
        if (nationality != null && nationality.isNotEmpty)
          'nationality': nationality,
        if (dietaryPreference != null && dietaryPreference.isNotEmpty)
          'dietaryPreference': dietaryPreference,
        'isSuspended': false,
        'createdAt': FieldValue.serverTimestamp(),
        'createdByAdmin': true,
      });

      await FirebaseAuth.instanceFor(app: secondaryApp).signOut();
    } finally {
      await secondaryApp.delete();
    }
  }

  /// Update an arbitrary user's profile fields (admin only).
  Future<void> adminUpdateUser(
    String uid, {
    required String name,
    required String role,
    String? nationality,
    String? dietaryPreference,
  }) async {
    await _firestore.collection('users').doc(uid).update({
      'name': name,
      'role': role,
      'nationality': nationality,
      'dietaryPreference': dietaryPreference,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Suspend / restore a user's access.
  Future<void> adminSetSuspended(String uid, bool suspended) async {
    await _firestore.collection('users').doc(uid).update({
      'isSuspended': suspended,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Delete a user's profile document and permanently block the account.
  ///
  /// The underlying Firebase Auth credential can only be *removed* from a
  /// privileged context (Admin SDK on a backend / Cloud Function), which this
  /// client app has no access to. To still guarantee a deleted user can never
  /// regain access, we drop a tombstone in `deletedUsers/{uid}`. The login flow
  /// checks this blocklist and force-signs-out + blocks any matching account, so
  /// the credential is effectively disabled even though it physically remains.
  Future<void> adminDeleteUser(String uid) async {
    final snap = await _firestore.collection('users').doc(uid).get();
    final email = (snap.data()?['email'] as String?) ?? '';

    await _firestore.collection('deletedUsers').doc(uid).set({
      'uid': uid,
      'email': email,
      'deletedAt': FieldValue.serverTimestamp(),
    });

    await _firestore.collection('users').doc(uid).delete();
  }

  /// Whether [uid] has been deleted/blocked by an admin (see [adminDeleteUser]).
  ///
  /// Fail-safe: if the tombstone read errors, return false and let the caller
  /// fall through to the profile check (a deleted user has no profile doc, so
  /// they are still blocked — just with the generic "not available" message).
  Future<bool> isAccountDeleted(String uid) async {
    try {
      final doc = await _firestore.collection('deletedUsers').doc(uid).get();
      return doc.exists;
    } catch (e) {
      debugPrint('isAccountDeleted check failed: $e');
      return false;
    }
  }

  /// Single decision point for "can this signed-in user enter the app?".
  ///
  /// Used by `AuthWrapper` as the sole gatekeeper so the login screen doesn't
  /// race it (competing sign-outs were making block messages flash past).
  Future<AccessResult> resolveAccess(String uid) async {
    if (await isAccountDeleted(uid)) {
      return const AccessResult(AccessStatus.deleted);
    }
    final profile = await getCurrentUserProfile(uid);
    if (profile == null) return const AccessResult(AccessStatus.missing);
    if (profile.isSuspended) {
      return AccessResult(AccessStatus.suspended, profile);
    }
    return AccessResult(AccessStatus.ok, profile);
  }
}

enum AccessStatus { ok, suspended, deleted, missing }

class AccessResult {
  final AccessStatus status;
  final AppUser? user;
  const AccessResult(this.status, [this.user]);
}
