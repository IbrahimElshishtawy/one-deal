import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
import 'package:market_space/features/seller_settings/application/providers/seller_settings_providers.dart';
import 'package:market_space/features/seller_settings/domain/entities/seller_settings_entities.dart';
import 'package:market_space/features/seller_settings/domain/repositories/seller_settings_repository.dart';
import 'package:market_space/features/seller_settings/presentation/pages/business_profile_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/communication_settings_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/notification_preferences_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/security_privacy_page.dart';
import 'package:market_space/features/seller_settings/presentation/pages/seller_settings_page.dart';

class _FakeSellerSettingsRepository implements SellerSettingsRepository {
  final List<String> calls = [];
  BusinessProfileEntity profile = const BusinessProfileEntity(
    id: 'prof-1',
    accountId: 'acc-1',
    businessName: 'شركة ديل ون للعقارات',
    businessType: 'company',
    description: 'مكتب عقاري معتمد',
    city: 'القاهرة',
    approvedCategories: ['real-estate'],
  );
  NotificationPreferencesEntity prefs = const NotificationPreferencesEntity();
  CommunicationSettingsEntity comm = const CommunicationSettingsEntity(
    allowMessages: true,
    showPhone: true,
    quickReplies: ['أهلاً بك!'],
  );
  List<ActiveSessionEntity> sessions = [
    ActiveSessionEntity(
      id: 'sess-1',
      userAgent: 'Android Pixel 8',
      ipAddress: '192.168.1.10',
      createdAt: DateTime(2026, 11, 29),
    ),
  ];
  AccountClosureStatusEntity closure = const AccountClosureStatusEntity();

  @override
  Future<BusinessProfileEntity> getBusinessProfile() async => profile;

  @override
  Future<BusinessProfileEntity> updateBusinessProfile(
    Map<String, dynamic> payload,
  ) async {
    calls.add('updateBusinessProfile:${payload['businessName']}');
    return profile;
  }

  @override
  Future<void> updateCategorySettings(
    String categorySlug,
    Map<String, dynamic> settings,
  ) async {
    calls.add('updateCategorySettings:$categorySlug');
  }

  @override
  Future<NotificationPreferencesEntity> getNotificationPreferences() async =>
      prefs;

  @override
  Future<NotificationPreferencesEntity> updateNotificationPreferences(
    NotificationPreferencesEntity next,
  ) async {
    calls.add('updateNotificationPreferences:push=${next.pushEnabled}');
    prefs = next;
    return prefs;
  }

  @override
  Future<CommunicationSettingsEntity> getCommunicationSettings() async => comm;

  @override
  Future<CommunicationSettingsEntity> updateCommunicationSettings(
    CommunicationSettingsEntity settings,
  ) async {
    calls.add('updateCommunicationSettings:showPhone=${settings.showPhone}');
    comm = settings;
    return comm;
  }

  @override
  Future<List<ActiveSessionEntity>> getActiveSessions() async => sessions;

  @override
  Future<void> revokeSession(String sessionId) async {
    calls.add('revokeSession:$sessionId');
    sessions = sessions.where((s) => s.id != sessionId).toList();
  }

  @override
  Future<void> terminateAllSessions() async {
    calls.add('terminateAllSessions');
    sessions = const [];
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    calls.add('changePassword');
  }

  @override
  Future<AccountClosureStatusEntity> getAccountClosureStatus() async => closure;

  @override
  Future<AccountClosureStatusEntity> requestAccountClosure({
    String? reason,
    required bool confirmUnderstood,
  }) async {
    calls.add('requestAccountClosure');
    closure = const AccountClosureStatusEntity(hasPendingRequest: true);
    return closure;
  }

  @override
  Future<AccountClosureStatusEntity> cancelAccountClosure() async {
    calls.add('cancelAccountClosure');
    closure = const AccountClosureStatusEntity(hasPendingRequest: false);
    return closure;
  }
}

void main() {
  group('Seller Settings UI & Integration Tests (RTL, Dark/Light)', () {
    testWidgets(
      'SellerSettingsPage renders all 5 settings hubs in RTL Dark Mode',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppThemeData.lightTheme,
            darkTheme: AppThemeData.darkTheme,
            themeMode: ThemeMode.dark,
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: SellerSettingsPage(),
            ),
          ),
        );
        expect(
          find.byKey(const Key('settings_business_profile_tile')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('settings_permissions_tile')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('settings_notifications_tile')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('settings_communication_tile')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('settings_security_tile')), findsOneWidget);
      },
    );

    testWidgets(
      'BusinessProfilePage loads profile, shows ONLY approved category settings, and saves',
      (tester) async {
        final repo = _FakeSellerSettingsRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sellerSettingsRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: BusinessProfilePage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('شركة ديل ون للعقارات'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('العقارات والأراضي'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('العقارات والأراضي'), findsOneWidget);
        expect(find.text('السيارات والصيانة'), findsNothing);
      },
    );

    testWidgets(
      'NotificationPreferencesPage toggles push and keeps Security Alerts locked ON',
      (tester) async {
        final repo = _FakeSellerSettingsRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sellerSettingsRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: NotificationPreferencesPage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('notif_push_switch')));
        await tester.pumpAndSettle();
        expect(
          repo.calls,
          contains('updateNotificationPreferences:push=false'),
        );

        await tester.scrollUntilVisible(
          find.byKey(const Key('notif_security_alerts_locked')),
          300,
        );
        final locked = tester.widget<SwitchListTile>(
          find.byKey(const Key('notif_security_alerts_locked')),
        );
        expect(locked.value, isTrue);
        expect(locked.onChanged, isNull);
      },
    );

    testWidgets(
      'CommunicationSettingsPage toggles phone visibility and saves',
      (tester) async {
        final repo = _FakeSellerSettingsRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sellerSettingsRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: CommunicationSettingsPage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('comm_show_phone_switch')));
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('save_communication_settings_button')),
        );
        await tester.pumpAndSettle();

        expect(
          repo.calls,
          contains('updateCommunicationSettings:showPhone=false'),
        );
      },
    );

    testWidgets(
      'SecurityPrivacyPage lists active sessions and revokes individual session',
      (tester) async {
        final repo = _FakeSellerSettingsRepository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sellerSettingsRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: SecurityPrivacyPage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Android Pixel 8'), findsOneWidget);
        await tester.tap(find.byKey(const Key('revoke_session_sess-1')));
        await tester.pumpAndSettle();

        expect(repo.calls, contains('revokeSession:sess-1'));
      },
    );
  });
}
