import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/transactions/data/repositories/transaction_center_repository.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';

final transactionCenterRepositoryProvider =
    Provider<TransactionCenterRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return TransactionCenterRepository(apiClient: apiClient);
    });

final myBuyerRequestsProvider =
    FutureProvider.autoDispose<List<BuyerRequestEntity>>((ref) async {
      final repo = ref.watch(transactionCenterRepositoryProvider);
      return repo.getMyBuyerRequests();
    });

final sectionBuyerRequestsProvider = FutureProvider.autoDispose
    .family<List<BuyerRequestEntity>, String>((ref, sectionSlug) async {
      final repo = ref.watch(transactionCenterRepositoryProvider);
      return repo.getMyBuyerRequests(sectionSlug: sectionSlug);
    });

final sellerIncomingRequestsProvider = FutureProvider.autoDispose
    .family<List<BuyerRequestEntity>, String?>((ref, sectionSlug) async {
      final repo = ref.watch(transactionCenterRepositoryProvider);
      return repo.getSellerIncomingRequests(sectionSlug: sectionSlug);
    });

final requestOffersProvider = FutureProvider.autoDispose
    .family<List<OfferEntity>, String>((ref, buyerRequestId) async {
      final repo = ref.watch(transactionCenterRepositoryProvider);
      return repo.getOffersForRequest(buyerRequestId);
    });

final activeWorkflowProvider = FutureProvider.autoDispose
    .family<WorkflowVersionEntity, String>((ref, sectionSlug) async {
      final repo = ref.watch(transactionCenterRepositoryProvider);
      return repo.getActiveWorkflow(sectionSlug: sectionSlug);
    });
