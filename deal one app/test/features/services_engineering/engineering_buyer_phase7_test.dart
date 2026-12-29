import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/engineering_buyer_repository.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_disputes_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_section_settings_page.dart';

class _Phase7FakeRepo implements EngineeringBuyerRepository {
  EngineeringPreferencesEntity prefs = const EngineeringPreferencesEntity();
  final List<EngineeringDisputeEntity> disputes;
  bool savedPrefs = false;

  _Phase7FakeRepo({
    this.disputes = const [],
  });

  @override
  Future<EngineeringPreferencesEntity> getPreferences() async => prefs;

  @override
  Future<EngineeringPreferencesEntity> updatePreferences(
    EngineeringPreferencesEntity updated,
  ) async {
    savedPrefs = true;
    prefs = updated;
    return updated;
  }

  @override
  Future<List<EngineeringDisputeEntity>> listDisputes() async => disputes;

  @override
  Future<void> addProviderFavorite(String accountId) async {}
  @override
  Future<void> addServiceFavorite(String listingId) async {}
  @override
  Future<void> cancelAppointment({
    required String appointmentId,
    required String reason,
  }) async {}
  @override
  Future<List<EngineeringComparisonItemEntity>> compareItems({
    required String targetType,
    required List<String> ids,
  }) async =>
      const [];
  @override
  Future<void> createMilestone({
    required String projectId,
    required String title,
    String? description,
  }) async {}
  @override
  Future<EngineeringProjectSummaryEntity> createProject({
    required String name,
    required String projectTypeKey,
    String? description,
    String? address,
    double? estimatedBudget,
  }) =>
      throw UnimplementedError();
  @override
  Future<EngineeringSavedLocationEntity> createSavedLocation(
    EngineeringLocationInput input,
  ) =>
      throw UnimplementedError();
  @override
  Future<void> decideChangeOrder({
    required String projectId,
    required String changeOrderId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) async {}
  @override
  Future<void> deleteSavedLocation(String id) async {}
  @override
  Future<EngineeringBudgetSummaryEntity> getBudgetSummary(String projectId) =>
      throw UnimplementedError();
  @override
  Future<EngineeringProjectDetailEntity> getProjectDetail(String projectId) =>
      throw UnimplementedError();
  @override
  Future<List<EngineeringAppointmentEntity>> listAppointments({
    String? status,
  }) async =>
      const [];
  @override
  Future<List<EngineeringDocumentEntity>> listDocuments({
    String category = 'all',
    String? search,
    int page = 1,
    int limit = 20,
  }) async =>
      const [];
  @override
  Future<List<EngineeringFavoriteItemEntity>> listFavorites({
    required EngineeringFavoritesTab tab,
    String? search,
    int page = 1,
    int limit = 20,
  }) async =>
      const [];
  @override
  Future<List<EngineeringProjectFileEntity>> listProjectFiles({
    required String projectId,
    String? category,
    String? search,
  }) async =>
      const [];
  @override
  Future<List<EngineeringProjectSummaryEntity>> listProjects({
    int page = 1,
    int limit = 20,
  }) async =>
      const [];
  @override
  Future<EngineeringReviewsBundle> listReviews() async =>
      const EngineeringReviewsBundle();
  @override
  Future<List<EngineeringSavedLocationEntity>> listSavedLocations({
    int page = 1,
    int limit = 20,
  }) async =>
      const [];
  @override
  Future<List<EngineeringTransactionSummaryEntity>> listTransactions({
    String statusBucket = 'all',
    int page = 1,
    int limit = 20,
  }) async =>
      const [];
  @override
  Future<void> removeProviderFavorite(String accountId) async {}
  @override
  Future<void> removeServiceFavorite(String listingId) async {}
  @override
  Future<void> reviewMilestone({
    required String projectId,
    required String milestoneId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) async {}
  @override
  Future<EngineeringSavedLocationEntity> setDefaultLocation(String id) =>
      throw UnimplementedError();
  @override
  Future<void> submitReview({
    required String transactionId,
    required int rating,
    String? comment,
  }) async {}
  @override
  Future<EngineeringSavedLocationEntity> updateSavedLocation(
    String id,
    EngineeringLocationInput input,
  ) =>
      throw UnimplementedError();
}

void main() {
  testWidgets('EngineeringDisputesPage renders engineering disputes in RTL', (
    tester,
  ) async {
    final repo = _Phase7FakeRepo(
      disputes: const [
        EngineeringDisputeEntity(
          id: 'disp-1',
          reference: 'DSP-1001',
          transactionId: 'tx-1',
          status: 'OPEN',
          category: 'QUALITY',
          reason: 'تأخر تسليم المخططات',
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [engineeringBuyerRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: EngineeringDisputesPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DSP-1001 • QUALITY'), findsOneWidget);
    expect(find.text('تأخر تسليم المخططات'), findsOneWidget);
  });

  testWidgets('EngineeringSectionSettingsPage toggles and saves preferences', (
    tester,
  ) async {
    final repo = _Phase7FakeRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [engineeringBuyerRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: EngineeringSectionSettingsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('eng_settings_notify_quotes')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('eng_settings_save_btn')));
    await tester.pumpAndSettle();

    expect(repo.savedPrefs, isTrue);
    expect(repo.prefs.notifyQuotes, isFalse);
  });
}
