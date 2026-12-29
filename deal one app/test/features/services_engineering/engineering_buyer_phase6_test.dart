import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/engineering_buyer_repository.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_appointments_page.dart';

class _Phase6FakeRepo implements EngineeringBuyerRepository {
  List<EngineeringAppointmentEntity> appointments;
  final List<String> actions = [];

  _Phase6FakeRepo({this.appointments = const []});

  @override
  Future<List<EngineeringAppointmentEntity>> listAppointments({
    String? status,
  }) async =>
      appointments;

  @override
  Future<void> cancelAppointment({
    required String appointmentId,
    required String reason,
  }) async {
    actions.add('cancel:$appointmentId');
    appointments = appointments.where((a) => a.id != appointmentId).toList();
  }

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

void main() {
  testWidgets('EngineeringAppointmentsPage renders appointments and cancels', (
    tester,
  ) async {
    final repo = _Phase6FakeRepo(
      appointments: const [
        EngineeringAppointmentEntity(
          id: 'appt-1',
          providerAccountId: 'prov-1',
          appointmentType: 'SITE_INSPECTION',
          address: 'التجمع الخامس، القاهرة الجديدة',
          status: 'CONFIRMED',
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
            child: EngineeringAppointmentsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('التجمع الخامس، القاهرة الجديدة'), findsOneWidget);
    await tester.tap(find.byKey(const Key('eng_appt_cancel_appt-1')));
    await tester.pumpAndSettle();

    expect(repo.actions, contains('cancel:appt-1'));
    expect(find.text('التجمع الخامس، القاهرة الجديدة'), findsNothing);
  });
}
