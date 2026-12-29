import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/engineering_buyer_repository.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_project_budget_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_project_library_page.dart';

class _Phase5FakeRepo implements EngineeringBuyerRepository {
  EngineeringBudgetSummaryEntity? budget;
  List<EngineeringProjectFileEntity> files;
  final List<String> actions = [];

  _Phase5FakeRepo({this.budget, this.files = const []});

  @override
  Future<EngineeringBudgetSummaryEntity> getBudgetSummary(
    String projectId,
  ) async =>
      budget!;

  @override
  Future<void> decideChangeOrder({
    required String projectId,
    required String changeOrderId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) async {
    actions.add('decide:$changeOrderId:$decision');
  }

  @override
  Future<List<EngineeringProjectFileEntity>> listProjectFiles({
    required String projectId,
    String? category,
    String? search,
  }) async =>
      files;

  @override
  Future<void> addProviderFavorite(String accountId) async {}
  @override
  Future<void> addServiceFavorite(String listingId) async {}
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
  Future<void> deleteSavedLocation(String id) async {}
  @override
  Future<EngineeringProjectDetailEntity> getProjectDetail(String projectId) =>
      throw UnimplementedError();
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
  @override
  Future<List<EngineeringAppointmentEntity>> listAppointments({
    String? status,
  }) async =>
      const [];
  @override
  Future<void> cancelAppointment({
    required String appointmentId,
    required String reason,
  }) async {}
  @override
  Future<EngineeringPreferencesEntity> getPreferences() async =>
      const EngineeringPreferencesEntity();
  @override
  Future<EngineeringPreferencesEntity> updatePreferences(
    EngineeringPreferencesEntity prefs,
  ) async =>
      prefs;
  @override
  Future<List<EngineeringDisputeEntity>> listDisputes() async => const [];
}

Widget _wrapRtl(Widget child, EngineeringBuyerRepository repo) {
  return ProviderScope(
    overrides: [
      engineeringBuyerRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: child,
      ),
    ),
  );
}

void main() {
  group('EngineeringProjectBudgetPage (Phase 5)', () {
    testWidgets('renders separated KPIs and approves a pending change order', (
      tester,
    ) async {
      final repo = _Phase5FakeRepo(
        budget: const EngineeringBudgetSummaryEntity(
          projectId: 'proj-1',
          originalEstimatedBudget: 120000,
          agreedContractsTotal: 90000,
          paidAmount: 40000,
          pendingPaymentAmount: 10000,
          approvedAdditionalCosts: 5000,
          remainingBalance: 55000,
          changeOrders: [
            EngineeringChangeOrderEntity(
              id: 'co-1',
              title: 'تعديل لوحة الكهرباء',
              reason: 'زيادة الأحمال',
              type: 'ADDITIONAL_COST',
              amount: 7500,
              status: 'PENDING_APPROVAL',
              version: 1,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        _wrapRtl(
          const EngineeringProjectBudgetPage(initialProjectId: 'proj-1'),
          repo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('40000 EGP'), findsOneWidget);
      expect(find.text('تعديل لوحة الكهرباء'), findsOneWidget);

      await tester.tap(find.byKey(const Key('eng_co_approve_co-1')));
      await tester.pumpAndSettle();
      expect(repo.actions, contains('decide:co-1:APPROVE'));
    });
  });

  group('EngineeringProjectLibraryPage (Phase 5)', () {
    testWidgets('renders categorized versioned project files in RTL', (
      tester,
    ) async {
      final repo = _Phase5FakeRepo(
        files: const [
          EngineeringProjectFileEntity(
            id: 'file-1',
            projectId: 'proj-1',
            title: 'مخطط معماري الدور الأرضي.pdf',
            category: 'ARCHITECTURAL',
            currentVersionNumber: 3,
            visibility: 'PROJECT_MEMBERS',
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapRtl(
          const EngineeringProjectLibraryPage(initialProjectId: 'proj-1'),
          repo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('eng_lib_cat_ARCHITECTURAL')), findsOneWidget);
      expect(find.text('مخطط معماري الدور الأرضي.pdf'), findsOneWidget);
      expect(find.text('v3 • ARCHITECTURAL • PROJECT_MEMBERS'), findsOneWidget);
    });
  });
}
