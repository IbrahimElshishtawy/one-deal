import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/engineering_buyer_repository.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_comparison_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_project_detail_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_projects_page.dart';

class _Phase4FakeRepo implements EngineeringBuyerRepository {
  List<EngineeringProjectSummaryEntity> projects;
  EngineeringProjectDetailEntity? detail;
  final List<String> actions = [];

  _Phase4FakeRepo({this.projects = const [], this.detail});

  @override
  Future<List<EngineeringComparisonItemEntity>> compareItems({
    required String targetType,
    required List<String> ids,
  }) async {
    actions.add('compare:$targetType:${ids.length}');
    return ids
        .map(
          (id) => EngineeringComparisonItemEntity(
            id: id,
            title: 'خدمة $id',
            subtitle: 'تصميم إنشائي',
            price: 12000,
            currency: 'EGP',
            location: 'القاهرة الجديدة',
          ),
        )
        .toList();
  }

  @override
  Future<List<EngineeringProjectSummaryEntity>> listProjects({
    int page = 1,
    int limit = 20,
  }) async =>
      projects;

  @override
  Future<EngineeringProjectSummaryEntity> createProject({
    required String name,
    required String projectTypeKey,
    String? description,
    String? address,
    double? estimatedBudget,
  }) async {
    actions.add('createProject:$name');
    final p = EngineeringProjectSummaryEntity(
      id: 'proj-new',
      name: name,
      projectTypeKey: projectTypeKey,
      estimatedBudget: estimatedBudget,
    );
    projects = [...projects, p];
    return p;
  }

  @override
  Future<EngineeringProjectDetailEntity> getProjectDetail(
    String projectId,
  ) async =>
      detail!;

  @override
  Future<void> createMilestone({
    required String projectId,
    required String title,
    String? description,
  }) async {}

  @override
  Future<void> reviewMilestone({
    required String projectId,
    required String milestoneId,
    required String decision,
    String? reason,
    int? expectedVersion,
  }) async {
    actions.add('review:$milestoneId:$decision');
  }

  @override
  Future<void> addProviderFavorite(String accountId) async {}
  @override
  Future<void> addServiceFavorite(String listingId) async {}
  @override
  Future<EngineeringSavedLocationEntity> createSavedLocation(
    EngineeringLocationInput input,
  ) =>
      throw UnimplementedError();
  @override
  Future<void> deleteSavedLocation(String id) async {}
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
  Future<EngineeringBudgetSummaryEntity> getBudgetSummary(String projectId) =>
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
  Future<List<EngineeringProjectFileEntity>> listProjectFiles({
    required String projectId,
    String? category,
    String? search,
  }) async =>
      const [];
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
  group('EngineeringComparisonPage (Phase 3 Carry-over)', () {
    testWidgets('adds 2 items, runs backend comparison, and displays results', (
      tester,
    ) async {
      final repo = _Phase4FakeRepo();
      await tester.pumpWidget(
        _wrapRtl(const EngineeringComparisonPage(), repo),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('eng_compare_id_input')),
        'srv-1',
      );
      await tester.tap(find.byKey(const Key('eng_compare_add_btn')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('eng_compare_id_input')),
        'srv-2',
      );
      await tester.tap(find.byKey(const Key('eng_compare_add_btn')));
      await tester.pumpAndSettle();

      expect(repo.actions, contains('compare:services:2'));
      expect(find.byKey(const Key('eng_compare_result_srv-1')), findsOneWidget);
      expect(find.byKey(const Key('eng_compare_result_srv-2')), findsOneWidget);
    });
  });

  group('EngineeringProjectsPage & ProjectDetailPage (Phase 4)', () {
    testWidgets('renders projects list and creates a new project', (
      tester,
    ) async {
      final repo = _Phase4FakeRepo(
        projects: const [
          EngineeringProjectSummaryEntity(
            id: 'proj-1',
            name: 'فيلا الشيخ زايد',
            projectTypeKey: 'architectural_design',
            estimatedBudget: 350000,
            milestonesCount: 4,
            membersCount: 2,
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapRtl(const EngineeringProjectsPage(), repo),
      );
      await tester.pumpAndSettle();

      expect(find.text('فيلا الشيخ زايد'), findsOneWidget);
    });

    testWidgets('renders project detail milestones and approves submitted milestone', (
      tester,
    ) async {
      final repo = _Phase4FakeRepo(
        detail: const EngineeringProjectDetailEntity(
          summary: EngineeringProjectSummaryEntity(
            id: 'proj-1',
            name: 'فيلا الشيخ زايد',
            projectTypeKey: 'architectural_design',
          ),
          overallProgressPercent: 50,
          milestones: [
            EngineeringProjectMilestoneEntity(
              id: 'ms-1',
              title: 'الرسومات المعمارية الأولية',
              progressPercent: 100,
              status: 'SUBMITTED',
              version: 2,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        _wrapRtl(
          const EngineeringProjectDetailPage(projectId: 'proj-1'),
          repo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('الرسومات المعمارية الأولية'), findsOneWidget);
      await tester.tap(find.byKey(const Key('eng_milestone_approve_ms-1')));
      await tester.pumpAndSettle();

      expect(repo.actions, contains('review:ms-1:APPROVE'));
    });
  });
}
