import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/engineering_buyer_repository.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_documents_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_reviews_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_transactions_page.dart';

class _Phase3FakeRepo implements EngineeringBuyerRepository {
  final List<EngineeringTransactionSummaryEntity> transactions;
  final List<EngineeringDocumentEntity> documents;
  EngineeringReviewsBundle reviews;
  final List<String> submittedReviews = [];

  _Phase3FakeRepo({
    this.transactions = const [],
    this.documents = const [],
    this.reviews = const EngineeringReviewsBundle(),
  });

  @override
  Future<List<EngineeringTransactionSummaryEntity>> listTransactions({
    String statusBucket = 'all',
    int page = 1,
    int limit = 20,
  }) async =>
      transactions;

  @override
  Future<List<EngineeringDocumentEntity>> listDocuments({
    String category = 'all',
    String? search,
    int page = 1,
    int limit = 20,
  }) async =>
      documents;

  @override
  Future<EngineeringReviewsBundle> listReviews() async => reviews;

  @override
  Future<void> submitReview({
    required String transactionId,
    required int rating,
    String? comment,
  }) async {
    submittedReviews.add('$transactionId:$rating:${comment ?? ''}');
    reviews = EngineeringReviewsBundle(
      pending: reviews.pending
          .where((p) => p.transactionId != transactionId)
          .toList(),
      submitted: [
        ...reviews.submitted,
        EngineeringReviewEntity(
          id: 'rev-new',
          listingId: 'srv-1',
          serviceTitle: 'تصميم إنشائي',
          rating: rating,
          comment: comment,
        ),
      ],
    );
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
  Future<List<EngineeringFavoriteItemEntity>> listFavorites({
    required EngineeringFavoritesTab tab,
    String? search,
    int page = 1,
    int limit = 20,
  }) async =>
      const [];
  @override
  Future<List<EngineeringSavedLocationEntity>> listSavedLocations({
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
  Future<EngineeringSavedLocationEntity> updateSavedLocation(
    String id,
    EngineeringLocationInput input,
  ) =>
      throw UnimplementedError();

  @override
  Future<List<EngineeringComparisonItemEntity>> compareItems({
    required String targetType,
    required List<String> ids,
  }) async =>
      const [];
  @override
  Future<List<EngineeringProjectSummaryEntity>> listProjects({
    int page = 1,
    int limit = 20,
  }) async =>
      const [];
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
  Future<EngineeringProjectDetailEntity> getProjectDetail(String projectId) =>
      throw UnimplementedError();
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
  }) async {}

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
  group('EngineeringTransactionsPage (Phase 3)', () {
    testWidgets('renders engineering transactions and 9 status buckets in RTL', (
      tester,
    ) async {
      final repo = _Phase3FakeRepo(
        transactions: const [
          EngineeringTransactionSummaryEntity(
            id: 'tx-eng-001',
            transactionType: 'RFQ',
            currentStatus: 'IN_PROGRESS',
            agreedAmount: 25000,
            currency: 'EGP',
            agreementStatus: 'CONFIRMED',
            paymentStatus: 'SUCCEEDED',
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapRtl(const EngineeringTransactionsPage(), repo),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('eng_tx_bucket_all')), findsOneWidget);
      expect(find.byKey(const Key('eng_tx_card_tx-eng-001')), findsOneWidget);
      expect(find.text('25000 EGP'), findsOneWidget);
    });
  });

  group('EngineeringDocumentsPage (Phase 3)', () {
    testWidgets('renders aggregated agreements, quotes, and payment receipts', (
      tester,
    ) async {
      final repo = _Phase3FakeRepo(
        documents: const [
          EngineeringDocumentEntity(
            id: 'doc-1',
            category: 'agreement',
            transactionId: 'tx-eng-001',
            title: 'اتفاقية تعامل #tx-eng-0',
            status: 'CONFIRMED',
            versionNumber: 2,
            amount: 25000,
            currency: 'EGP',
          ),
        ],
      );

      await tester.pumpWidget(
        _wrapRtl(const EngineeringDocumentsPage(), repo),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('eng_doc_cat_agreement')), findsOneWidget);
      expect(find.byKey(const Key('eng_doc_card_doc-1')), findsOneWidget);
      expect(find.text('اتفاقية تعامل #tx-eng-0'), findsOneWidget);
    });
  });

  group('EngineeringReviewsPage (Phase 3)', () {
    testWidgets('displays pending review, submits rating, and shows submitted tab', (
      tester,
    ) async {
      final repo = _Phase3FakeRepo(
        reviews: const EngineeringReviewsBundle(
          pending: [
            PendingEngineeringReviewEntity(
              transactionId: 'tx-done-1',
              listingId: 'srv-1',
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        _wrapRtl(const EngineeringReviewsPage(), repo),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('eng_rate_tx_tx-done-1')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('eng_review_comment_field')),
        'عمل هندسي ممتاز',
      );
      await tester.tap(find.byKey(const Key('eng_review_submit_btn')));
      await tester.pumpAndSettle();

      expect(repo.submittedReviews, contains('tx-done-1:5:عمل هندسي ممتاز'));

      await tester.tap(find.byKey(const Key('eng_reviews_tab_submitted')));
      await tester.pumpAndSettle();
      expect(find.text('عمل هندسي ممتاز'), findsOneWidget);
    });
  });
}
