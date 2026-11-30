import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/settings/data/repositories/user_settings_repository_impl.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/domain/repositories/user_settings_repository.dart';

final userSettingsRepositoryProvider = Provider<UserSettingsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return UserSettingsRepositoryImpl(apiClient: apiClient);
});

final userSettingsProvider = FutureProvider.autoDispose<UserSettingsEntity>(
  (ref) => ref.watch(userSettingsRepositoryProvider).getUserSettings(),
);

final userActiveSessionsProvider =
    FutureProvider.autoDispose<List<UserActiveSessionEntity>>(
  (ref) => ref.watch(userSettingsRepositoryProvider).getActiveSessions(),
);

final userNotificationPreferencesProvider =
    FutureProvider.autoDispose<UserNotificationPreferencesEntity>(
  (ref) =>
      ref.watch(userSettingsRepositoryProvider).getNotificationPreferences(),
);

final deletionEligibilityProvider =
    FutureProvider.autoDispose<DeletionEligibilityEntity>(
  (ref) => ref.watch(userSettingsRepositoryProvider).getDeletionEligibility(),
);

final supportFaqProvider = FutureProvider.autoDispose<List<FaqItemEntity>>(
  (ref) => ref.watch(userSettingsRepositoryProvider).getFaq(),
);

final supportTicketsProvider =
    FutureProvider.autoDispose<List<SupportTicketEntity>>(
  (ref) => ref.watch(userSettingsRepositoryProvider).getSupportTickets(),
);

final supportTicketDetailProvider =
    FutureProvider.autoDispose.family<SupportTicketEntity, String>(
  (ref, ticketId) =>
      ref.watch(userSettingsRepositoryProvider).getSupportTicketById(ticketId),
);

final legalDocumentProvider =
    FutureProvider.autoDispose.family<LegalDocumentEntity, String>(
  (ref, type) =>
      ref.watch(userSettingsRepositoryProvider).getLegalDocument(type),
);
