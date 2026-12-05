import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/membership/data/repositories/membership_repository.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';
import 'package:market_space/features/membership/presentation/pages/my_memberships_hub_page.dart';
import 'package:market_space/features/membership/presentation/pages/section_onboarding_page.dart';
import 'package:market_space/features/membership/presentation/providers/membership_providers.dart';
import 'package:market_space/features/membership/presentation/widgets/section_membership_banner.dart';

class _FakeMembershipRepository implements MembershipRepository {
  final MySectionMembershipsSnapshot snapshot;
  final SectionOnboardingConfigEntity? onboardingConfig;

  _FakeMembershipRepository({required this.snapshot, this.onboardingConfig});

  @override
  Future<MySectionMembershipsSnapshot> getMySectionMemberships() async =>
      snapshot;

  @override
  Future<SectionOnboardingConfigEntity> getSectionOnboardingConfig(
    String sectionSlug,
  ) async => onboardingConfig!;

  @override
  Future<MembershipApplicationEntity> createApplication({
    required String sectionSlug,
    required String activityTypeId,
    required Map<String, dynamic> applicationData,
    String? idempotencyKey,
  }) async => MembershipApplicationEntity(
    id: 'app-new',
    sectionId: 'sec-1',
    activityTypeId: activityTypeId,
    status: SectionMembershipStatus.draft,
    applicationData: applicationData,
  );

  @override
  Future<MembershipApplicationEntity> updateApplication({
    required String applicationId,
    String? activityTypeId,
    required Map<String, dynamic> applicationData,
  }) async => MembershipApplicationEntity(
    id: applicationId,
    sectionId: 'sec-1',
    activityTypeId: activityTypeId ?? 'act-1',
    status: SectionMembershipStatus.draft,
    applicationData: applicationData,
  );

  @override
  Future<MembershipDocumentEntity> uploadDocument({
    required String applicationId,
    required String documentType,
    required String originalFileName,
    required String mimeType,
    required int fileSizeBytes,
    required String fileUrl,
  }) async => MembershipDocumentEntity(
    id: 'doc-1',
    documentType: documentType,
    originalFileName: originalFileName,
    mimeType: mimeType,
    fileUrl: fileUrl,
    status: 'UPLOADED',
  );

  @override
  Future<MembershipApplicationEntity> submitApplication(
    String applicationId,
  ) async => MembershipApplicationEntity(
    id: applicationId,
    sectionId: 'sec-1',
    activityTypeId: 'act-1',
    status: SectionMembershipStatus.pending,
  );

  @override
  Future<MembershipApplicationEntity> resubmitApplication({
    required String applicationId,
    required Map<String, dynamic> applicationData,
  }) async => MembershipApplicationEntity(
    id: applicationId,
    sectionId: 'sec-1',
    activityTypeId: 'act-1',
    status: SectionMembershipStatus.pending,
    applicationData: applicationData,
  );
}

MySectionMembershipsSnapshot _sampleSnapshot() {
  return const MySectionMembershipsSnapshot(
    approvedSections: ['real-estate'],
    items: [
      SectionMembershipItemEntity(
        section: MarketplaceSectionEntity(
          id: 'sec-re',
          slug: 'real-estate',
          nameAr: 'العقارات والأراضي',
          nameEn: 'Real Estate & Land',
          joinCtaAr: 'انضم كتاجر عقارات',
          joinCtaEn: 'Join as Real Estate Seller',
        ),
        status: SectionMembershipStatus.approved,
        isApproved: true,
        activityNameAr: 'مكتب عقاري',
        activityNameEn: 'Real Estate Office',
        permissions: ['listing.create', 'listing.publish'],
      ),
      SectionMembershipItemEntity(
        section: MarketplaceSectionEntity(
          id: 'sec-srv',
          slug: 'services',
          nameAr: 'الخدمات والهندسة',
          nameEn: 'Services & Engineering',
          joinCtaAr: 'قدّم طلب للانضمام كمقدم خدمة',
          joinCtaEn: 'Apply as Service Provider',
        ),
        status: SectionMembershipStatus.pending,
        isApproved: false,
      ),
      SectionMembershipItemEntity(
        section: MarketplaceSectionEntity(
          id: 'sec-bm',
          slug: 'building-materials',
          nameAr: 'مواد البناء والكهرباء',
          nameEn: 'Building Materials',
          joinCtaAr: 'قدّم طلب للانضمام كمورد',
          joinCtaEn: 'Apply as Supplier',
        ),
        status: SectionMembershipStatus.notApplied,
        isApproved: false,
      ),
      SectionMembershipItemEntity(
        section: MarketplaceSectionEntity(
          id: 'sec-fash',
          slug: 'fashion',
          nameAr: 'الأزياء والإكسسوارات',
          nameEn: 'Fashion & Accessories',
          joinCtaAr: 'قدّم طلب للانضمام كبائع',
          joinCtaEn: 'Apply as Seller',
        ),
        status: SectionMembershipStatus.rejected,
        isApproved: false,
        latestApplication: MembershipApplicationEntity(
          id: 'app-fash',
          sectionId: 'sec-fash',
          activityTypeId: 'act-fash',
          status: SectionMembershipStatus.rejected,
          rejectionReason: 'صورة الهوية غير واضحة',
        ),
      ),
    ],
  );
}

class _AuthSessionNotifier extends SessionNotifier {
  @override
  SessionState build() =>
      const SessionState(status: SessionStatus.authenticated, userId: 'user-1');
}

void main() {
  test('AccountCapabilities strictly isolates approved sections', () {
    final caps = AccountCapabilities(
      isAuthenticated: true,
      activeAccount: const UserAccountEntity(
        id: 'acc-1',
        displayName: 'Ibrahim',
        slug: 'ibrahim',
        accountType: 'company',
        verificationStatus: 'approved',
        isActive: true,
        role: 'owner',
      ),
      approvedSectionSlugs: const {'real-estate'},
    );

    expect(caps.isActivatedSellerForSection('real-estate'), isTrue);
    expect(caps.isActivatedSellerForSection('services'), isFalse);
    expect(caps.isActivatedSellerForSection('building-materials'), isFalse);
    expect(caps.isActivatedSellerForSection('cars'), isFalse);
    expect(caps.isActivatedSellerForSection('fashion'), isFalse);
  });

  testWidgets('SectionMembershipBanner renders contextual status per section', (
    tester,
  ) async {
    final snapshot = _sampleSnapshot();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionProvider.overrideWith(_AuthSessionNotifier.new),
          mySectionMembershipsProvider.overrideWith((ref) async => snapshot),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    SectionMembershipBanner(sectionSlug: 'real-estate'),
                    SectionMembershipBanner(sectionSlug: 'services'),
                    SectionMembershipBanner(sectionSlug: 'building-materials'),
                    SectionMembershipBanner(sectionSlug: 'fashion'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Approved Real Estate hides banner on Home
    expect(
      find.byKey(const Key('section_membership_banner_real-estate')),
      findsNothing,
    );
    // Pending Services shows pending status
    expect(find.text('تم استلام طلب الانضمام'), findsOneWidget);
    // Not applied Building Materials shows backend CTA
    expect(find.text('قدّم طلب للانضمام كمورد'), findsOneWidget);
    // Rejected Fashion shows rejection reason and resubmit button
    expect(find.textContaining('صورة الهوية غير واضحة'), findsOneWidget);
    expect(find.text('إعادة التقديم'), findsOneWidget);
  });

  testWidgets(
    'MyMembershipsHubPage displays multiple independent memberships',
    (tester) async {
      final snapshot = _sampleSnapshot();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mySectionMembershipsProvider.overrideWith((ref) async => snapshot),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MyMembershipsHubPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('membership_open_dashboard_real-estate')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('membership_apply_btn_building-materials')),
        findsOneWidget,
      );
      expect(find.text('عضوية مفعّلة'), findsOneWidget);
      expect(find.text('قيد الانتظار'), findsOneWidget);
      expect(find.text('مرفوض'), findsOneWidget);
    },
  );

  testWidgets(
    'SectionOnboardingPage renders dynamic backend fields per activity',
    (tester) async {
      const config = SectionOnboardingConfigEntity(
        section: MarketplaceSectionEntity(
          id: 'sec-re',
          slug: 'real-estate',
          nameAr: 'العقارات والأراضي',
          nameEn: 'Real Estate',
          joinCtaAr: 'انضم كتاجر عقارات',
          joinCtaEn: 'Join as Real Estate Seller',
        ),
        activityTypes: [
          BusinessActivityTypeEntity(
            id: 'act-owner',
            slug: 'property_owner',
            nameAr: 'مالك عقار',
            nameEn: 'Property Owner',
            requiresCommercialRegister: false,
            fields: [
              OnboardingFieldConfig(
                key: 'businessName',
                labelAr: 'الاسم الشخصي',
                labelEn: 'Full Name',
                type: 'text',
                required: true,
              ),
            ],
            documents: [
              DocumentRequirementConfig(
                documentType: 'NATIONAL_ID',
                labelAr: 'صورة البطاقة',
                labelEn: 'National ID',
                required: true,
              ),
            ],
          ),
          BusinessActivityTypeEntity(
            id: 'act-office',
            slug: 'real_estate_office',
            nameAr: 'مكتب عقاري',
            nameEn: 'Real Estate Office',
            requiresCommercialRegister: true,
            fields: [
              OnboardingFieldConfig(
                key: 'businessName',
                labelAr: 'اسم المكتب العقاري',
                labelEn: 'Office Name',
                type: 'text',
                required: true,
              ),
              OnboardingFieldConfig(
                key: 'commercialRegisterNumber',
                labelAr: 'رقم السجل التجاري',
                labelEn: 'Commercial Register',
                type: 'text',
                required: true,
              ),
            ],
            documents: [
              DocumentRequirementConfig(
                documentType: 'COMMERCIAL_REGISTER',
                labelAr: 'السجل التجاري',
                labelEn: 'Commercial Register Doc',
                required: true,
              ),
            ],
          ),
        ],
      );

      final repo = _FakeMembershipRepository(
        snapshot: const MySectionMembershipsSnapshot(),
        onboardingConfig: config,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            membershipRepositoryProvider.overrideWithValue(repo),
            mySectionMembershipsProvider.overrideWith(
              (ref) async => const MySectionMembershipsSnapshot(),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SectionOnboardingPage(sectionSlug: 'real-estate'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially Property Owner: commercialRegisterNumber is NOT shown
      expect(
        find.byKey(const Key('onboarding_field_commercialRegisterNumber')),
        findsNothing,
      );
      expect(find.byKey(const Key('attach_doc_NATIONAL_ID')), findsOneWidget);

      // Switch to Real Estate Office: commercialRegisterNumber & COMMERCIAL_REGISTER appear!
      await tester.tap(
        find.byKey(const Key('activity_chip_real_estate_office')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('onboarding_field_commercialRegisterNumber')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('attach_doc_COMMERCIAL_REGISTER')),
        findsOneWidget,
      );
    },
  );
}
