import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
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

/// Unified Business Activity Center page.
/// Strictly composes independent widgets; each widget owns its own async state
/// so a failure in one section never breaks or blocks the rest of the center.
class BusinessCenterPage extends ConsumerWidget {
  const BusinessCenterPage({super.key});

  Future<void> _refreshAll(WidgetRef ref) async {
    ref.invalidate(businessCenterOverviewProvider);
    ref.invalidate(businessActivitiesProvider);
    ref.invalidate(businessListingsProvider);
    ref.invalidate(businessInquiriesProvider);
    ref.invalidate(businessConversationsProvider);
    ref.invalidate(businessAnalyticsProvider);
    ref.invalidate(businessApplicationsProvider);
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        title: Text(
          isArabic ? 'مركز الأنشطة التجارية' : 'Business Activity Center',
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshAll(ref),
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 32),
          children: const [
            BusinessCenterHeader(),
            SizedBox(height: 14),
            BusinessCenterStatsWidget(),
            SizedBox(height: 14),
            BusinessCenterQuickActions(),
            SizedBox(height: 14),
            BusinessActivitiesSection(),
            SizedBox(height: 14),
            BusinessListingsSummaryWidget(),
            SizedBox(height: 14),
            BusinessInquiriesWidget(),
            SizedBox(height: 14),
            BusinessConversationsSummaryWidget(),
            SizedBox(height: 14),
            BusinessAnalyticsSummaryWidget(),
            SizedBox(height: 14),
            BusinessApplicationsSummaryWidget(),
            SizedBox(height: 14),
            BusinessSettingsWidget(),
          ],
        ),
      ),
    );
  }
}
