import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/providers/app_settings_providers.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/core/storage/storage_keys.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/domain/repositories/user_settings_repository.dart';
import 'package:market_space/features/settings/presentation/pages/appearance_settings_page.dart';
import 'package:market_space/features/settings/presentation/pages/delete_account_page.dart';
import 'package:market_space/features/settings/presentation/pages/language_settings_page.dart';
import 'package:market_space/features/settings/presentation/pages/legal_content_page.dart';
import 'package:market_space/features/settings/presentation/pages/notification_settings_page.dart';

class _InMemoryPrefs implements PreferencesService {
  final Map<String, Object> _store = {};

  @override
  Future<void> clear() async => _store.clear();

  @override
  Future<bool?> getBool(String key) async => _store[key] as bool?;

  @override
  Future<int?> getInt(String key) async => _store[key] as int?;

  @override
  Future<double?> getDouble(String key) async => _store[key] as double?;

  @override
  Future<String?> getString(String key) async => _store[key] as String?;

  @override
  Future<void> remove(String key) async => _store.remove(key);

  @override
  Future<void> setBool(String key, bool value) async => _store[key] = value;

  @override
  Future<void> setInt(String key, int value) async => _store[key] = value;

  @override
  Future<void> setDouble(String key, double value) async =>
      _store[key] = value;

  @override
  Future<void> setString(String key, String value) async => _store[key] = value;
}

class _FakeUserSettingsRepository implements UserSettingsRepository {
  UserNotificationPreferencesEntity prefs =
      const UserNotificationPreferencesEntity();
  DeletionEligibilityEntity eligibility = const DeletionEligibilityEntity(
    canDeleteImmediately: false,
    hasPassword: true,
    requiresPasswordVerification: true,
    requiresConfirmationPhrase: false,
    activeListingsCount: 2,
    activeConfirmedBookingsCount: 1,
    pendingBookingsCount: 0,
    openRfqsCount: 0,
    hasPendingClosureRequest: false,
    blockingReason: 'ACTIVE_CONFIRMED_BOOKINGS',
    retentionNoticeAr: 'إشعار الاحتفاظ بالبيانات',
    retentionNoticeEn: 'Data retention notice',
  );
  LegalDocumentEntity legalDoc = const LegalDocumentEntity(
    type: 'terms',
    slug: 'terms-and-conditions',
    version: 'pending-approval',
    isOfficialContent: false,
    requiresLegalApproval: true,
    titleAr: 'الشروط والأحكام',
    titleEn: 'Terms & Conditions',
    noticeAr: 'بانتظار اعتماد الفريق القانوني',
    noticeEn: 'Pending legal team approval',
  );

  @override
  Future<UserNotificationPreferencesEntity> getNotificationPreferences() async =>
      prefs;

  @override
  Future<UserNotificationPreferencesEntity> updateNotificationPreferences(
    Map<String, dynamic> patch,
  ) async {
    prefs = prefs.copyWith(
      appointmentUpdates: patch['appointmentUpdates'] as bool?,
      promotionalNotifications: patch['promotionalNotifications'] as bool?,
    );
    return prefs;
  }

  @override
  Future<DeletionEligibilityEntity> getDeletionEligibility() async =>
      eligibility;

  @override
  Future<LegalDocumentEntity> getLegalDocument(String type) async => legalDoc;

  @override
  Future<void> deleteAccountSecurely({
    required bool confirmUnderstood,
    String? password,
    String? confirmationPhrase,
    String? reason,
    bool acknowledgeActiveListings = false,
  }) async {}

  @override
  Future<List<FaqItemEntity>> getFaq() async => const [];

  @override
  Future<List<SupportTicketEntity>> getSupportTickets({
    String? status,
    String? category,
  }) async =>
      const [];

  @override
  Future<SupportTicketEntity> createSupportTicket({
    required String subject,
    required String description,
    required String category,
    String? relatedListingId,
    List<String>? attachments,
  }) async {
    return SupportTicketEntity(
      id: 't-1',
      subject: subject,
      description: description,
      category: category,
      status: 'OPEN',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<UserSettingsEntity> getUserSettings() async => UserSettingsEntity(
        userId: 'u-1',
        preferredLanguage: 'ar',
        preferredTheme: 'system',
        hasPassword: true,
        phone: '+201001234567',
        isPhoneVerified: true,
        notificationPreferences: prefs,
      );

  @override
  Future<UserSettingsEntity> updateUserSettings({
    String? preferredLanguage,
    String? preferredTheme,
  }) =>
      getUserSettings();
}

void main() {
  testWidgets('LanguageSettingsPage switches locale between ar and en', (
    tester,
  ) async {
    final prefs = _InMemoryPrefs();
    final container = ProviderContainer(
      overrides: [
        preferencesServiceProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: const LanguageSettingsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(container.read(appLocaleProvider).languageCode, 'ar');

    await tester.tap(find.byKey(const Key('language_option_en')));
    await tester.pumpAndSettle();

    expect(container.read(appLocaleProvider).languageCode, 'en');
    expect(await prefs.getString(StorageKeys.languageCode), 'en');
  });

  testWidgets('AppearanceSettingsPage switches ThemeMode and persists', (
    tester,
  ) async {
    final prefs = _InMemoryPrefs();
    final container = ProviderContainer(
      overrides: [
        preferencesServiceProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AppearanceSettingsPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('theme_option_dark')));
    await tester.pumpAndSettle();

    expect(container.read(appThemeModeProvider), ThemeMode.dark);
    expect(await prefs.getString(StorageKeys.themeMode), 'dark');
  });

  testWidgets('NotificationSettingsPage loads preferences and locks security ON',
      (tester) async {
    final fakeRepo = _FakeUserSettingsRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userSettingsRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(home: NotificationSettingsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Appointments & Inspections'), findsOneWidget);
    expect(find.text('Account Security (Always On)'), findsOneWidget);
  });

  testWidgets('TermsPage shows pending-approval notice when CMS is empty', (
    tester,
  ) async {
    final fakeRepo = _FakeUserSettingsRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userSettingsRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(home: TermsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Official Legal Content Pending Approval'),
      findsOneWidget,
    );
  });

  testWidgets('DeleteAccountPage blocks deletion when confirmed bookings exist',
      (tester) async {
    final fakeRepo = _FakeUserSettingsRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userSettingsRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(home: DeleteAccountPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('confirmed inspections are active'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('delete_account_submit_button')), findsNothing);
  });
}
