import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import '../../data/repositories/home_living_chat_repository.dart';

final homeLivingChatRepositoryProvider =
    Provider<HomeLivingChatRepository>((ref) {
  return HomeLivingChatRepository(ref.read(apiClientProvider));
});
