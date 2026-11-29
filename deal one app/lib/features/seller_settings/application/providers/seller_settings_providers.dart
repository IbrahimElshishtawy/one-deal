import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/seller_settings/data/repositories/seller_settings_repository_impl.dart';
import 'package:market_space/features/seller_settings/domain/entities/seller_settings_entities.dart';
import 'package:market_space/features/seller_settings/domain/repositories/seller_settings_repository.dart';

final sellerSettingsRepositoryProvider =
    Provider<SellerSettingsRepository>((ref) {
  return SellerSettingsRepositoryImpl(apiClient: ref.watch(apiClientProvider));
});

/// Independent provider for Seller Business Profile state.
final businessProfileProvider =
    FutureProvider.autoDispose<BusinessProfileEntity>((ref) async {
  return ref.watch(sellerSettingsRepositoryProvider).getBusinessProfile();
});

/// Independent provider for User Notification Preferences state.
final notificationPreferencesProvider =
    FutureProvider.autoDispose<NotificationPreferencesEntity>((ref) async {
  return ref
      .watch(sellerSettingsRepositoryProvider)
      .getNotificationPreferences();
});

/// Independent provider for Seller Communication & Privacy Settings state.
final communicationSettingsProvider =
    FutureProvider.autoDispose<CommunicationSettingsEntity>((ref) async {
  return ref.watch(sellerSettingsRepositoryProvider).getCommunicationSettings();
});

/// Independent provider for Active Sessions list.
final activeSessionsProvider =
    FutureProvider.autoDispose<List<ActiveSessionEntity>>((ref) async {
  return ref.watch(sellerSettingsRepositoryProvider).getActiveSessions();
});

/// Independent provider for Account Closure Request status.
final accountClosureStatusProvider =
    FutureProvider.autoDispose<AccountClosureStatusEntity>((ref) async {
  return ref.watch(sellerSettingsRepositoryProvider).getAccountClosureStatus();
});
