import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:agrograde/shared/models/user_model.dart';

class AuthService {
  // ── Firebase active check ──────────────────────────────────────────────────
  static bool get isFirebaseAvailable {
    try {
      Firebase.app();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Current Firebase user stream ──────────────────────────────────────────
  static Stream<User?> get userStream {
    try {
      if (isFirebaseAvailable) {
        return FirebaseAuth.instance.authStateChanges();
      }
    } catch (_) {}
    return Stream.value(null);
  }

  static Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    String resolvedEmail = email.trim();
    if (!resolvedEmail.contains('@')) {
      if (isFirebaseAvailable) {
        final query = await FirebaseFirestore.instance
            .collection('users')
            .where('name_lowercase', isEqualTo: resolvedEmail.toLowerCase())
            .limit(1)
            .get();
        if (query.docs.isEmpty) {
          final queryBackup = await FirebaseFirestore.instance
              .collection('users')
              .where('name', isEqualTo: resolvedEmail)
              .limit(1)
              .get();
          if (queryBackup.docs.isEmpty) {
            throw Exception('No account found with username: $resolvedEmail');
          }
          resolvedEmail = queryBackup.docs.first.get('email') as String;
        } else {
          resolvedEmail = query.docs.first.get('email') as String;
        }
      } else {
        resolvedEmail = '$resolvedEmail@agrograde.io';
      }
    }

    if (isFirebaseAvailable) {
      try {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: resolvedEmail,
          password: password.trim(),
        );
        if (cred.user == null) return null;
        final model = await _fetchUserModel(cred.user!.uid);
        if (model == null) {
          throw Exception('User profile not found in Firestore. Please verify database registration.');
        }
        return model;
      } catch (e) {
        debugPrint('[AuthService] Firebase Auth error: $e');
        rethrow;
      }
    }

    // 🛠️ Local Sandbox Mode: Sign in with fallback mock accounts
    if (email.trim().toLowerCase().contains('admin')) {
      return UserModel(
        uid: 'mock_admin_uid',
        name: 'Mock Administrator',
        email: 'admin@agrograde.io',
        role: UserRole.admin,
        isActive: true,
        createdAt: DateTime.now(),
      );
    } else {
      return UserModel(
        uid: 'mock_staff_uid',
        name: 'Mock Inspector',
        email: 'inspector@agrograde.io',
        role: UserRole.staff,
        isActive: true,
        createdAt: DateTime.now(),
      );
    }
  }

  // ── Fetch user document from Firestore ────────────────────────────────────
  static Future<UserModel?> _fetchUserModel(String uid) async {
    try {
      if (isFirebaseAvailable) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        if (doc.exists) {
          return UserModel.fromFirestore(doc);
        }
      }
    } catch (_) {}
    return null;
  }

  // ── Convenience: re-fetch current user profile ────────────────────────────
  static Future<UserModel?> getCurrentUser() async {
    try {
      if (isFirebaseAvailable) {
        final u = FirebaseAuth.instance.currentUser;
        if (u != null) {
          return _fetchUserModel(u.uid);
        }
      }
    } catch (_) {}
    return null;
  }

  // ── Sign out ──────────────────────────────────────────────────────────────
  static Future<void> signOut() async {
    try {
      if (isFirebaseAvailable) {
        await FirebaseAuth.instance.signOut();
      }
    } catch (_) {}
  }

  // ── Check role from Firestore ─────────────────────────────────────────────
  static Future<UserRole> getCurrentRole() async {
    final user = await getCurrentUser();
    return user?.role ?? UserRole.unknown;
  }

  static Future<void> createStaffAccount({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    bool isActive = true,
  }) async {
    if (isFirebaseAvailable) {
      FirebaseApp? tempApp;
      try {
        tempApp = await Firebase.initializeApp(
          name: 'TempRegisterApp',
          options: Firebase.app().options,
        );
        final secondaryAuth = FirebaseAuth.instanceFor(app: tempApp);
        final cred = await secondaryAuth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password.trim(),
        );
        final uid = cred.user!.uid;
        await secondaryAuth.signOut();

        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'name': name.trim(),
          'name_lowercase': name.trim().toLowerCase(),
          'email': email.trim(),
          'role': role.name,
          'createdAt': FieldValue.serverTimestamp(),
          'isActive': isActive,
        });
      } catch (e) {
        debugPrint('[AuthService] Create user account error: $e');
        rethrow;
      } finally {
        if (tempApp != null) {
          try {
            await tempApp.delete();
          } catch (_) {}
        }
      }
      return;
    }

    // Sandbox log
    debugPrint('Sandbox Mode: Created user account for $name ($email) with role ${role.name}');
  }

  // ── Admin: deactivate / reactivate a staff account ────────────────────────
  static Future<void> setStaffActive(String uid, {required bool isActive}) async {
    if (isFirebaseAvailable) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(uid).update({'isActive': isActive});
      } catch (e) {
        debugPrint('[AuthService] Set staff active error: $e');
        rethrow;
      }
      return;
    }

    // Sandbox log
    debugPrint('Sandbox Mode: Set user $uid active status to $isActive');
  }
}
