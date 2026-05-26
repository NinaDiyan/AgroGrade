import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/user_repository.dart';
import '../services/firestore_service.dart';
import '../../shared/models/user_model.dart';

// ── Repository singleton ──────────────────────────────────────────────────

final userRepoProvider = Provider<UserRepository>((ref) {
  return UserRepository(
    isFirebaseAvailable: FirestoreService.isFirebaseAvailable,
  );
});

// ── Admin: staff list stream ──────────────────────────────────────────────

final staffListProvider = StreamProvider<List<UserModel>>((ref) {
  final repo = ref.read(userRepoProvider);
  return repo.watchStaff();
});

// ── Admin: ALL users stream (admin + staff) ──────────────────────────────

final allUsersProvider = StreamProvider<List<UserModel>>((ref) {
  final repo = ref.read(userRepoProvider);
  return repo.watchAll();
});
