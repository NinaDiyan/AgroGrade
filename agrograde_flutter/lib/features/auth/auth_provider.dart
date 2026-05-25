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
  @override
  AuthState build() {
    // Listen to Firebase auth state changes
    AuthService.userStream.listen((firebaseUser) async {
      if (firebaseUser == null) {
        state = const AuthState();
      } else {
        final userModel = await AuthService.getCurrentUser();
        state = AuthState(user: userModel);
      }
    });
    return const AuthState(isLoading: true);
  }

  Future<bool> signIn({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await AuthService.signIn(email: email, password: password);
      if (user == null) {
        state = state.copyWith(isLoading: false, error: 'User not found in database.');
        return false;
      }
      if (!user.isActive) {
        await AuthService.signOut();
        state = state.copyWith(isLoading: false, error: 'Account deactivated. Contact admin.');
        return false;
      }
      state = AuthState(user: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _mapError(e.toString()));
      return false;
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
    if (m.contains('user-not-found') || m.contains('wrong-password') || m.contains('invalid-credential')) {
      return 'Incorrect email or password.';
    }
    if (m.contains('too-many-requests')) return 'Too many attempts. Try again later.';
    if (m.contains('network')) return 'No internet connection.';
    return 'Sign-in failed. Please try again.';
  }
}

// ── Public providers ───────────────────────────────────────────────────────

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authProvider).user;
});
