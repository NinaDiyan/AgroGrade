import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/quotation_repository.dart';
import '../services/firestore_service.dart';
import '../../shared/models/quotation_model.dart';

final quotationRepoProvider = Provider<QuotationRepository>((ref) {
  return QuotationRepository(
    isFirebaseAvailable: FirestoreService.isFirebaseAvailable,
  );
});

final quotationsProvider = StreamProvider<List<QuotationModel>>((ref) {
  final repo = ref.read(quotationRepoProvider);
  return repo.watchAll();
});
