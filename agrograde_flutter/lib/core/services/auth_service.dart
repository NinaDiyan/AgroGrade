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

  /// Resolves an email address or username into the account email address.
  static Future<String> resolveEmail(String emailOrUsername) async {
    final trimmed = emailOrUsername.trim();
    if (trimmed.contains('@')) return trimmed;

    if (isFirebaseAvailable) {
      final lower = trimmed.toLowerCase();
      final usersRef = FirebaseFirestore.instance.collection('users');

      final query = await usersRef
          .where('name_lowercase', isEqualTo: lower)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) {
        return query.docs.first.get('email') as String;
      }

      final queryBackup = await usersRef
          .where('name', isEqualTo: trimmed)
          .limit(1)
          .get();
      if (queryBackup.docs.isNotEmpty) {
        return queryBackup.docs.first.get('email') as String;
      }

      // Fallback scan for legacy user docs without `name_lowercase`
      final allUsers = await usersRef.get();
      for (final doc in allUsers.docs) {
        final name = (doc.data()['name'] ?? '').toString().trim().toLowerCase();
        if (name == lower) {
          return doc.get('email') as String;
        }
      }

      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No account found with username: $trimmed',
      );
    }

    return '$trimmed@agrograde.io';
  }

  static Future<UserModel?> signIn({
    required String email,
    required String password,
    UserRole? expectedRole,
  }) async {
    final resolvedEmail = await resolveEmail(email);

    if (isFirebaseAvailable) {
      try {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: resolvedEmail,
          password: password.trim(),
        );
        if (cred.user == null) return null;
        final model = await _fetchUserModel(cred.user!.uid);
        if (model == null) {
          await FirebaseAuth.instance.signOut();
          throw FirebaseAuthException(
            code: 'profile-not-found',
            message: 'User profile not found in Firestore.',
          );
        }
        return model;
      } catch (e) {
        debugPrint('[AuthService] Firebase Auth error: $e');
        rethrow;
      }
    }

    // 🛠️ Local Sandbox Mode: Sign in with fallback mock accounts
    final role = expectedRole ??
        (email.trim().toLowerCase().contains('admin')
            ? UserRole.admin
            : UserRole.staff);
    if (role == UserRole.admin) {
      return UserModel(
        uid: 'mock_admin_uid',
        name: 'Mock Administrator',
        email: resolvedEmail,
        role: UserRole.admin,
        isActive: true,
        createdAt: DateTime.now(),
      );
    } else {
      return UserModel(
        uid: 'mock_staff_uid',
        name: 'Mock Inspector',
        email: resolvedEmail,
        role: UserRole.staff,
        isActive: true,
        createdAt: DateTime.now(),
      );
    }
  }

  /// Sends a Firebase password reset email (or simulates in sandbox mode)
  /// and returns the resolved email address.
  static Future<String> sendPasswordResetEmail(String emailOrUsername) async {
    final resolvedEmail = await resolveEmail(emailOrUsername);
    if (isFirebaseAvailable) {
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: resolvedEmail);
        debugPrint('[AuthService] Password reset email sent to $resolvedEmail');
        return resolvedEmail;
      } catch (e) {
        debugPrint('[AuthService] Password reset error: $e');
        rethrow;
      }
    }

    debugPrint('[AuthService] Sandbox Mode: Password reset email simulated for $resolvedEmail');
    return resolvedEmail;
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
