import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/real_estate/offers/data/repositories/real_estate_offers_repository.dart';
import 'package:market_space/features/real_estate/offers/domain/models/real_estate_offer_models.dart';

final myRealEstateOffersProvider = FutureProvider.autoDispose
    .family<List<RealEstateOfferWorkflow>, String?>((ref, offerType) async {
      final repo = ref.watch(realEstateOffersRepositoryProvider);
      return repo.listMyOffers(offerType: offerType);
    });

final incomingRealEstateOffersProvider = FutureProvider.autoDispose
    .family<List<RealEstateOfferWorkflow>, String?>((ref, offerType) async {
      final repo = ref.watch(realEstateOffersRepositoryProvider);
      return repo.listIncomingOffers(offerType: offerType);
    });

final realEstateOfferDetailProvider = FutureProvider.autoDispose
    .family<RealEstateOfferWorkflow, String>((ref, workflowId) async {
      final repo = ref.watch(realEstateOffersRepositoryProvider);
      return repo.getOfferDetail(workflowId);
    });
