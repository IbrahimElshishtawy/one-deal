import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/business_center/presentation/pages/business_center_page.dart';
import 'package:market_space/features/business_center/presentation/providers/business_activities_provider.dart';
import 'package:market_space/features/business_center/presentation/providers/business_analytics_provider.dart';
import 'package:market_space/features/business_center/presentation/providers/business_applications_provider.dart';
import 'package:market_space/features/business_center/presentation/providers/business_center_overview_provider.dart';
import 'package:market_space/features/business_center/presentation/providers/business_conversations_provider.dart';
import 'package:market_space/features/business_center/presentation/providers/business_inquiries_provider.dart';
import 'package:market_space/features/business_center/presentation/providers/business_listings_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/activities/business_activities_section.dart';
import 'package:market_space/features/business_center/presentation/widgets/analytics/business_analytics_summary_widget.dart';
import 'package:market_space/features/business_center/presentation/widgets/applications/business_applications_summary_widget.dart';
import 'package:market_space/features/business_center/presentation/widgets/conversations/business_conversations_summary_widget.dart';
import 'package:market_space/features/business_center/presentation/widgets/inquiries/business_inquiries_widget.dart';
import 'package:market_space/features/business_center/presentation/widgets/listings/business_listings_summary_widget.dart';
import 'package:market_space/features/business_center/presentation/widgets/overview/business_center_header.dart';
import 'package:market_space/features/business_center/presentation/widgets/overview/business_center_quick_actions.dart';
import 'package:market_space/features/business_center/presentation/widgets/overview/business_center_stats_widget.dart';
import 'package:market_space/features/business_center/presentation/widgets/settings/business_settings_widget.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';

const _sampleOverview = BusinessCenterOverviewEntity(
  businessIdentity: BusinessIdentityEntity(
    accountId: 'acc-1',
    displayName: 'إبراهيم للعقارات',
    accountType: 'office',
    verificationStatus: 'approved',
  ),
  approvedActivitiesCount: 1,
  approvedSections: ['real-estate'],
  stats: BusinessOverviewStatsEntity(
    activeListings: 4,
    pendingListings: 1,
    newInquiries: 2,
    unreadConversations: 3,
    totalListingViews: 250,
    approvedBusinessActivities: 1,
  ),
  quickActions: [
    BusinessQuickActionEntity(
      id: 'add_listing',
      labelAr: 'إضافة إعلان',
      labelEn: 'Add Listing',
      permission: 'listing.create',
      sectionSlug: 'real-estate',
    ),
    BusinessQuickActionEntity(
      id: 'manage_activities',
      labelAr: 'إدارة الأنشطة',
      labelEn: 'Manage Activities',
      permission: 'public',
    ),
  ],
);

const _sampleActivities = [
  BusinessActivityEntity(
    id: 'mem-re',
    section: MarketplaceSectionEntity(
      id: 's-re',
      slug: 'real-estate',
      nameAr: 'العقارات والأراضي',
      nameEn: 'Real Estate',
      joinCtaAr: 'انضم كتاجر عقارات',
      joinCtaEn: 'Join Real Estate',
    ),
    status: SectionMembershipStatus.approved,
    isApproved: true,
    activityNameAr: 'مكتب عقاري',
    activityNameEn: 'Real Estate Office',
    activeListingsCount: 4,
    permissions: ['listing.create', 'listing.publish'],
  ),
  BusinessActivityEntity(
    id: 'sec-srv',
    section: MarketplaceSectionEntity(
      id: 's-srv',
      slug: 'services',
      nameAr: 'الخدمات والهندسة',
      nameEn: 'Services',
      joinCtaAr: 'قدّم طلب للانضمام كمقدم خدمة',
      joinCtaEn: 'Apply as Service Provider',
    ),
    status: SectionMembershipStatus.pending,
    isApproved: false,
  ),
];

Widget _wrap(Widget child, List<Override> overrides) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'BusinessCenterHeader & Stats & QuickActions render independently',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            children: [
              BusinessCenterHeader(),
              BusinessCenterStatsWidget(),
              BusinessCenterQuickActions(),
            ],
          ),
          [
            businessCenterOverviewProvider.overrideWith(
              (ref) async => _sampleOverview,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('إبراهيم للعقارات'), findsOneWidget);
      expect(find.text('الأنشطة المعتمدة: 1'), findsOneWidget);
      expect(find.text('250'), findsOneWidget);
      expect(find.byKey(const Key('quick_action_add_listing')), findsOneWidget);
      expect(find.byKey(const Key('quick_action_add_product')), findsNothing);
    },
  );

  testWidgets(
    'BusinessActivitiesSection renders approved and pending cards independently',
    (tester) async {
      await tester.pumpWidget(
        _wrap(const BusinessActivitiesSection(), [
          businessActivitiesProvider.overrideWith(
            (ref) async => _sampleActivities,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('activity_open_dashboard_real-estate')),
        findsOneWidget,
      );
      expect(find.text('عضوية مفعّلة'), findsOneWidget);
      expect(find.text('قيد الانتظار'), findsOneWidget);
    },
  );

  testWidgets(
    'Listings, Inquiries, Conversations, Analytics, Applications & Settings widgets render',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            children: [
              BusinessListingsSummaryWidget(),
              BusinessInquiriesWidget(),
              BusinessConversationsSummaryWidget(),
              BusinessAnalyticsSummaryWidget(),
              BusinessApplicationsSummaryWidget(),
              BusinessSettingsWidget(),
            ],
          ),
          [
            businessListingsProvider.overrideWith(
              (ref) async => const BusinessListingsSummaryEntity(
                total: 3,
                active: 2,
                pending: 1,
                rejected: 0,
                draft: 0,
                expired: 0,
                items: [
                  BusinessListingItemEntity(
                    id: 'l1',
                    title: 'شقة بالتجمع',
                    price: 3500000,
                    currency: 'EGP',
                    sectionSlug: 'real-estate',
                    moderationStatus: 'approved',
                    publicationStatus: 'published',
                    viewsCount: 90,
                  ),
                ],
              ),
            ),
            businessInquiriesProvider.overrideWith(
              (ref) async => const BusinessInquiriesSummaryEntity(
                newCount: 1,
                pending: 0,
                responded: 1,
                closed: 0,
                total: 2,
                items: [
                  BusinessInquiryItemEntity(
                    id: 'inq-1',
                    reference: 'BK-01',
                    sectionSlug: 'real-estate',
                    relatedTitle: 'معاينة شقة',
                    customerName: 'أحمد علي',
                    status: 'new',
                  ),
                ],
              ),
            ),
            businessConversationsProvider.overrideWith(
              (ref) async => const BusinessConversationsSummaryEntity(
                unreadCount: 1,
                total: 1,
                items: [
                  BusinessConversationItemEntity(
                    id: 'c-1',
                    sectionSlug: 'real-estate',
                    listingTitle: 'شقة بالتجمع',
                    customerName: 'سارة محمد',
                    lastMessageText: 'هل السعر قابل للتفاوض؟',
                    unreadMessagesCount: 2,
                  ),
                ],
              ),
            ),
            businessAnalyticsProvider.overrideWith(
              (ref) async => const BusinessAnalyticsEntity(
                dateRange: '30d',
                totalViews: 400,
                totalContactClicks: 45,
                totalFavorites: 18,
                totalInquiries: 20,
                inquiryConversionRate: 5.0,
                topViewedListings: [
                  BusinessTopListingMetric(
                    id: 'l1',
                    title: 'شقة بالتجمع',
                    sectionSlug: 'real-estate',
                    viewsCount: 200,
                    contactClicks: 20,
                  ),
                ],
              ),
            ),
            businessApplicationsProvider.overrideWith((ref) async => const []),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('شقة بالتجمع'), findsAtLeastNWidgets(1));
      expect(find.text('أحمد علي • real-estate'), findsOneWidget);
      expect(find.text('سارة محمد'), findsOneWidget);
      expect(find.text('المشاهدات: 400'), findsOneWidget);
      expect(find.text('الملف التجاري وبيانات التواصل'), findsOneWidget);
    },
  );

  testWidgets(
    'Failure in Analytics does NOT break BusinessCenterPage or Activities',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessCenterOverviewProvider.overrideWith(
              (ref) async => _sampleOverview,
            ),
            businessActivitiesProvider.overrideWith(
              (ref) async => _sampleActivities,
            ),
            businessListingsProvider.overrideWith(
              (ref) async => const BusinessListingsSummaryEntity(
                total: 0,
                active: 0,
                pending: 0,
                rejected: 0,
                draft: 0,
                expired: 0,
                items: [],
              ),
            ),
            businessInquiriesProvider.overrideWith(
              (ref) async => const BusinessInquiriesSummaryEntity(
                newCount: 0,
                pending: 0,
                responded: 0,
                closed: 0,
                total: 0,
                items: [],
              ),
            ),
            businessConversationsProvider.overrideWith(
              (ref) async => const BusinessConversationsSummaryEntity(
                unreadCount: 0,
                total: 0,
                items: [],
              ),
            ),
            // Intentionally fail analytics only!
            businessAnalyticsProvider.overrideWith(
              (ref) async => throw Exception('Analytics timeout'),
            ),
            businessApplicationsProvider.overrideWith((ref) async => const []),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: BusinessCenterPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header & Activities still work cleanly!
      expect(find.byKey(const Key('business_center_header')), findsOneWidget);
      expect(find.text('إبراهيم للعقارات'), findsOneWidget);

      // Scroll down to Analytics widget and verify graceful error state with Retry
      await tester.drag(find.byType(ListView), const Offset(0, -1400));
      await tester.pumpAndSettle();
      expect(find.text('فشل تحميل التحليلات'), findsOneWidget);
    },
  );
}
