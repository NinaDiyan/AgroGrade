import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:agrograde/core/services/auth_service.dart';
import 'package:agrograde/shared/models/user_model.dart';

// ── Auth State ─────────────────────────────────────────────────────────────

class AuthState {
  final UserModel? user;
  final bool isLoading;
  final String? error;

  const AuthState({this.user, this.isLoading = false, this.error});

  bool get isAuthenticated => user != null;
  bool get isAdmin => user?.role == UserRole.admin;
  bool get isStaff => user?.role == UserRole.staff;

  AuthState copyWith({
    UserModel? user,
    bool? isLoading,
    String? error,
    bool clearUser = false,
    bool clearError = false,
  }) =>
      AuthState(
        user: clearUser ? null : (user ?? this.user),
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
      );
}

// ── Auth Notifier ──────────────────────────────────────────────────────────

class AuthNotifier extends Notifier<AuthState> {
  bool _isSigningIn = false;

  @override
  AuthState build() {
    // Listen to Firebase auth state changes
    AuthService.userStream.listen((firebaseUser) async {
      if (_isSigningIn) return;
      if (firebaseUser == null) {
        state = const AuthState();
      } else {
        final userModel = await AuthService.getCurrentUser();
        if (_isSigningIn) return;
        if (userModel != null && !userModel.isActive) {
          await AuthService.signOut();
          state = const AuthState();
          return;
        }
        state = AuthState(user: userModel);
      }
    });
    return const AuthState(isLoading: true);
  }

  Future<bool> signIn({
    required String email,
    required String password,
    UserRole? expectedRole,
  }) async {
    _isSigningIn = true;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await AuthService.signIn(
        email: email,
        password: password,
        expectedRole: expectedRole,
      );
      if (user == null) {
        state = state.copyWith(isLoading: false, error: 'User not found in database.');
        return false;
      }
      if (!user.isActive) {
        await AuthService.signOut();
        state = state.copyWith(isLoading: false, error: 'Account deactivated. Contact admin.');
        return false;
      }
      if (expectedRole != null && user.role != expectedRole) {
        await AuthService.signOut();
        final roleError = user.role == UserRole.admin
            ? 'This account is registered as Admin. Please switch to the Admin tab.'
            : 'This account is registered as Staff. Please switch to the Staff tab.';
        state = state.copyWith(isLoading: false, error: roleError);
        return false;
      }
      state = AuthState(user: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _mapError(e.toString()));
      return false;
    } finally {
      _isSigningIn = false;
    }
  }

  Future<({bool success, String? email, String? error})> sendPasswordResetEmail(
    String emailOrUsername, {
    String languageCode = 'en',
  }) async {
    try {
      final resolvedEmail = await AuthService.sendPasswordResetEmail(
        emailOrUsername,
        languageCode: languageCode,
      );
      return (success: true, email: resolvedEmail, error: null);
    } catch (e) {
      return (success: false, email: null, error: _mapError(e.toString()));
    }
  }

  Future<void> signOut() async {
    await AuthService.signOut();
    state = const AuthState();
  }

  void signInMock(UserRole role) {
    final mockUser = UserModel(
      uid: role == UserRole.admin ? 'mock_admin_uid' : 'mock_staff_uid',
      name: role == UserRole.admin ? 'Mock Administrator' : 'Mock Inspector',
      email: role == UserRole.admin ? 'admin@agrograde.io' : 'inspector@agrograde.io',
      role: role,
      createdAt: DateTime.now(),
    );
    state = AuthState(user: mockUser);
  }

  String _mapError(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('user-not-found')) {
      return 'No account found with that email or username.';
    }
    if (m.contains('wrong-password') || m.contains('invalid-credential')) {
      return 'Incorrect email or password.';
    }
    if (m.contains('invalid-email')) {
      return 'Please enter a valid email address.';
    }
    if (m.contains('profile-not-found')) {
      return 'User profile not found in database. Contact admin.';
    }
    if (m.contains('user-disabled')) {
      return 'Account disabled. Contact admin.';
    }
    if (m.contains('non-deliverable-email')) {
      return 'This account uses an internal placeholder email and cannot receive reset emails. Please contact IT.';
    }
    if (m.contains('operation-not-allowed')) {
      return 'Password reset is disabled in Firebase Auth settings. Contact IT.';
    }
    if (m.contains('quota-exceeded')) {
      return 'Email reset quota exceeded. Please try again later or contact IT.';
    }
    if (m.contains('too-many-requests')) {
      return 'Too many attempts. Try again later.';
    }
    if (m.contains('network-request-failed') || m.contains('network')) {
      return 'No internet connection.';
    }
    return 'Sign-in failed. Please try again.';
  }
}

// ── Public providers ───────────────────────────────────────────────────────

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authProvider).user;
});
