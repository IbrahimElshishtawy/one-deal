import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';
import 'package:market_space/features/transactions/data/repositories/transaction_center_repository.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';
import 'package:market_space/features/transactions/presentation/screens/buyer_transaction_center_screen.dart';
import 'package:market_space/features/transactions/presentation/screens/seller_transaction_center_screen.dart';
import 'package:market_space/features/transactions/presentation/screens/transaction_detail_screen.dart';

class _FakeTransactionCenterRepository implements TransactionCenterRepository {
  int createRequestCalls = 0;
  int submitOfferCalls = 0;
  int acceptOfferCalls = 0;
  int counterOfferCalls = 0;
  int confirmDeliveryCalls = 0;

  final List<BuyerRequestEntity> requests = [
    BuyerRequestEntity(
      id: 'req-1',
      reference: 'BR-TEST-001',
      sectionSlug: 'appliances-decor',
      title: 'ثلاجة إنفرتر 18 قدم',
      description: 'مطلوب ثلاجة بحالة ممتازة مع ضمان وتوصيل للقاهرة',
      status: 'RECEIVING_OFFERS',
      acceptanceMode: 'EXCLUSIVE',
      currency: 'EGP',
      offersCount: 1,
    ),
  ];

  final List<OfferEntity> offers = [
    const OfferEntity(
      id: 'off-1',
      reference: 'OF-TEST-001',
      offerVersion: 1,
      proposerRole: 'SELLER',
      status: 'SUBMITTED',
      subtotalAmount: 22000,
      deliveryFee: 300,
      totalAmount: 22300,
      currency: 'EGP',
      estimatedDays: 2,
      notes: 'توصيل مجاني داخل القاهرة مع ضمان 5 سنوات',
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<WorkflowVersionEntity> getActiveWorkflow({
    required String sectionSlug,
    String? transactionType,
  }) async =>
      const WorkflowVersionEntity(
        id: 'wf-1',
        versionNumber: 1,
        status: 'PUBLISHED',
        steps: [
          WorkflowStepEntity(
            stepKey: 'agreement',
            nameEn: 'Agreement',
            nameAr: 'الاتفاق',
            sortOrder: 1,
            mappedMainStatus: 'AGREEMENT_PENDING',
            isTerminal: false,
            allowCancellation: true,
          ),
          WorkflowStepEntity(
            stepKey: 'completed',
            nameEn: 'Completed',
            nameAr: 'مكتمل',
            sortOrder: 2,
            mappedMainStatus: 'COMPLETED',
            isTerminal: true,
            allowCancellation: false,
          ),
        ],
      );

  @override
  Future<Map<String, dynamic>> confirmDelivery(String fulfillmentId) async {
    confirmDeliveryCalls++;
    return {'fulfillmentId': fulfillmentId, 'status': 'COMPLETED'};
  }

  @override
  Future<List<BuyerRequestEntity>> getMyBuyerRequests({
    String? sectionSlug,
    int limit = 20,
  }) async =>
      requests;

  @override
  Future<List<BuyerRequestEntity>> getSellerIncomingRequests({
    String? sectionSlug,
    String? accountId,
    int limit = 20,
  }) async =>
      requests;

  @override
  Future<BuyerRequestEntity> createBuyerRequest({
    required String sectionSlug,
    required String title,
    required String description,
    required String idempotencyKey,
    double? budgetMin,
    double? budgetMax,
    String acceptanceMode = 'EXCLUSIVE',
    String? listingId,
  }) async {
    createRequestCalls++;
    final created = BuyerRequestEntity(
      id: 'req-new',
      reference: 'BR-NEW-002',
      sectionSlug: sectionSlug,
      title: title,
      description: description,
      status: 'PUBLISHED',
      acceptanceMode: acceptanceMode,
      currency: 'EGP',
    );
    requests.add(created);
    return created;
  }

  @override
  Future<List<OfferEntity>> getOffersForRequest(String buyerRequestId) async =>
      offers;

  @override
  Future<Map<String, dynamic>> acceptOffer(String offerId) async {
    acceptOfferCalls++;
    return {'offerId': offerId, 'status': 'ACCEPTED'};
  }

  @override
  Future<OfferEntity> counterOffer({
    required String offerId,
    required double subtotalAmount,
    required String idempotencyKey,
    String? notes,
  }) async {
    counterOfferCalls++;
    return OfferEntity(
      id: 'off-2',
      reference: 'OF-TEST-002',
      offerVersion: 2,
      proposerRole: 'BUYER',
      status: 'SUBMITTED',
      subtotalAmount: subtotalAmount,
      deliveryFee: 300,
      totalAmount: subtotalAmount + 300,
      currency: 'EGP',
      notes: notes,
    );
  }

  @override
  Future<OfferEntity> submitSellerOffer({
    required String buyerRequestId,
    required double subtotalAmount,
    required String idempotencyKey,
    double deliveryFee = 0,
    int? estimatedDays,
    String? notes,
    String? accountId,
  }) async {
    submitOfferCalls++;
    return OfferEntity(
      id: 'off-seller-1',
      reference: 'OF-SELLER-1',
      offerVersion: 1,
      proposerRole: 'SELLER',
      status: 'SUBMITTED',
      subtotalAmount: subtotalAmount,
      deliveryFee: deliveryFee,
      totalAmount: subtotalAmount + deliveryFee,
      currency: 'EGP',
      notes: notes,
    );
  }
}

void main() {
  testWidgets(
    'Buyer Center -> Create Request -> Open Offers -> Counter & Accept without layout overflow on 360x800',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRepo = _FakeTransactionCenterRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            transactionCenterRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const BuyerTransactionCenterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial request card renders cleanly
      expect(find.text('ثلاجة إنفرتر 18 قدم'), findsOneWidget);

      // 1. Tap Create Request FAB and submit form
      await tester.tap(find.text('طلب احتياج جديد'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'غسالة أطباق');
      await tester.enterText(
        find.byType(TextField).at(1),
        'مطلوب غسالة أطباق جديدة بالضمان',
      );
      await tester.tap(find.text('نشر الطلب'));
      await tester.pumpAndSettle();
      expect(fakeRepo.createRequestCalls, 1);

      // 2. Tap Request card -> navigates to RequestOffersScreen
      await tester.tap(find.text('ثلاجة إنفرتر 18 قدم'));
      await tester.pumpAndSettle();
      expect(find.textContaining('22300.00 EGP'), findsOneWidget);

      // 3. Tap Counter Offer button & submit counter-offer
      await tester.tap(find.byKey(const Key('counter_offer_off-1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('counter_price_field')), '20500');
      await tester.tap(find.byKey(const Key('submit_counter_btn')));
      await tester.pumpAndSettle();
      expect(fakeRepo.counterOfferCalls, 1);

      // 4. Tap Accept Offer button
      await tester.tap(find.byKey(const Key('accept_offer_off-1')));
      await tester.pumpAndSettle();
      expect(fakeRepo.acceptOfferCalls, 1);
      expect(find.text('تم قبول العرض وبدء التعامل الرسمي'), findsOneWidget);
    },
  );

  testWidgets(
    'Seller Center -> Submit Offer button works without layout overflow on 360x800',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRepo = _FakeTransactionCenterRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            transactionCenterRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const SellerTransactionCenterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ثلاجة إنفرتر 18 قدم'), findsOneWidget);

      // Tap Submit Offer button
      await tester.tap(find.text('تقديم عرض سعر'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), '21500');
      await tester.enterText(find.byType(TextField).at(1), 'عرض شامل التوصيل');
      await tester.tap(find.text('إرسال العرض'));
      await tester.pumpAndSettle();

      expect(fakeRepo.submitOfferCalls, 1);
    },
  );

  testWidgets(
    'TransactionDetailScreen renders dynamic workflow, Confirm Delivery & Open Dispute on 360x800',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final fakeRepo = _FakeTransactionCenterRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            transactionCenterRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const TransactionDetailScreen(
              transactionId: 'tx-12345678',
              sectionSlug: 'appliances-decor',
              currentStepKey: 'agreement',
              mainStatus: 'AWAITING_ACCEPTANCE',
              fulfillmentId: 'ful-1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('الاتفاق'), findsOneWidget);
      expect(find.text('مكتمل'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm_delivery_btn')));
      await tester.pumpAndSettle();
      expect(fakeRepo.confirmDeliveryCalls, 1);

      await tester.tap(find.byKey(const Key('open_dispute_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('dispute_reason_field')),
        'المنتج به عيب صناعة واضح',
      );
      await tester.tap(find.byKey(const Key('submit_dispute_btn')));
      await tester.pumpAndSettle();
      expect(find.text('تم تسجيل النزاع للمراجعة الإدارية'), findsOneWidget);
    },
  );
}
