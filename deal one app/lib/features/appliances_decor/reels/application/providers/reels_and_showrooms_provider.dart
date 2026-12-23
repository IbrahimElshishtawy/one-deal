import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import '../../data/repositories/reels_and_showrooms_repository.dart';

final reelsAndShowroomsRepositoryProvider =
    Provider<ReelsAndShowroomsRepository>((ref) {
  return ReelsAndShowroomsRepository(ref.read(apiClientProvider));
});

final homeLivingReelsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.read(reelsAndShowroomsRepositoryProvider).listPublishedReels();
});

final myShowroomAppointmentsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.read(reelsAndShowroomsRepositoryProvider).listMyAppointments();
});
