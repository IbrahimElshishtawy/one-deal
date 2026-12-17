import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_brand_mark.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_responsive_metrics.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_collections_tab.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_comparison_tab.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_journey_states.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_overview_tab.dart';
import 'package:market_space/features/buyer_journey/presentation/widgets/buyer_saved_listings_tab.dart';

/// Main Buyer Journey Center screen hosted on the buyer's Favorites (`/favorites`) tab.
///
/// UI-only implementation backed by local Riverpod mock state ([buyerJourneyProvider]).
/// Preserves buyer favorites across buyer/seller mode switches.
class BuyerJourneyCenterPage extends ConsumerWidget {
  const BuyerJourneyCenterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(buyerJourneyProvider);
    final notifier = ref.read(buyerJourneyProvider.notifier);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    final m = BuyerResponsiveMetrics.of(context);
    final hPad = m.pageHorizontalPadding;

    return Scaffold(
      key: const Key('buyer_journey_center_page'),
      backgroundColor: BuyerJourneyTheme.canvasBg(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Compact Branded Header
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 6),
              child: Row(
                children: [
                  Container(
                    width: m.isExtraCompact ? 34 : 38,
                    height: m.isExtraCompact ? 34 : 38,
                    decoration: BoxDecoration(
                      color: BuyerJourneyTheme.surface(context),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: BuyerJourneyTheme.border(context),
                      ),
                    ),
                    child: Center(
                      child: DealOneBrandMark(
                        size: m.isExtraCompact ? 22 : 24,
                        isActive: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic ? 'المفضلة' : 'Favorites',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: m.isExtraCompact ? 16 : 17,
                            fontWeight: FontWeight.w800,
                            color: BuyerJourneyTheme.textPrimary(context),
                          ),
                        ),
                        Text(
                          isArabic
                              ? 'مركز رحلة المشتري'
                              : 'Buyer Journey Center',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: m.metaSize,
                            color: BuyerJourneyTheme.textMuted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Demonstrative Data Badge + QA View State Menu
                  PopupMenuButton<BuyerViewStateMode>(
                    key: const Key('buyer_state_preview_menu'),
                    tooltip: isArabic
                        ? 'معاينة حالات الواجهة (بيانات توضيحية)'
                        : 'Preview UI States (Demo)',
                    color: BuyerJourneyTheme.surface(context),
                    onSelected: notifier.setViewStateMode,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: BuyerViewStateMode.normal,
                        child: Text(
                          isArabic ? 'الوضع الطبيعي (بيانات توضيحية)' : 'Normal (Demo Data)',
                          style: TextStyle(
                            color: BuyerJourneyTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      PopupMenuItem(
                        value: BuyerViewStateMode.empty,
                        child: Text(
                          isArabic ? 'معاينة الحالة الفارغة' : 'Preview Empty State',
                          style: TextStyle(
                            color: BuyerJourneyTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      PopupMenuItem(
                        value: BuyerViewStateMode.loading,
                        child: Text(
                          isArabic ? 'معاينة حالة التحميل' : 'Preview Loading State',
                          style: TextStyle(
                            color: BuyerJourneyTheme.textPrimary(context),
                          ),
                        ),
                      ),
                      PopupMenuItem(
                        value: BuyerViewStateMode.error,
                        child: Text(
                          isArabic ? 'معاينة حالة الخطأ' : 'Preview Error State',
                          style: TextStyle(
                            color: BuyerJourneyTheme.textPrimary(context),
                          ),
                        ),
                      ),
                    ],
                    child: Container(
                      key: const Key('buyer_demo_data_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: BuyerJourneyTheme.copperAmber.withValues(
                          alpha: 0.14,
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: BuyerJourneyTheme.copperAmber.withValues(
                            alpha: 0.35,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.science_outlined,
                            size: 14,
                            color: BuyerJourneyTheme.copperWarm,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isArabic ? 'بيانات توضيحية' : 'Demo Data',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: BuyerJourneyTheme.copperWarm,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Compact 4-Section Segmented Tab Strip
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 2, hPad, 4),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: BuyerJourneyTheme.surface(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: BuyerJourneyTheme.border(context)),
                ),
                child: Row(
                  children: BuyerJourneySection.values.map((section) {
                    final selected = state.activeSection == section;
                    return Expanded(
                      child: InkWell(
                        key: Key('buyer_section_tab_${section.id}'),
                        onTap: () => notifier.setSection(section),
                        borderRadius: BorderRadius.circular(9),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 3,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? BuyerJourneyTheme.navyPrimary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (m.showTabIcons) ...[
                                Icon(
                                  section.icon,
                                  size: 14,
                                  color: selected
                                      ? Colors.white
                                      : BuyerJourneyTheme.textMuted(context),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Flexible(
                                child: Text(
                                  section.label(isArabic: isArabic),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: m.isExtraCompact ? 10.5 : 11.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? Colors.white
                                        : BuyerJourneyTheme.textSecondary(
                                            context,
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(growable: false),
                ),
              ),
            ),

            // Body Content with Smooth Transitions + Loading/Error States
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _buildBody(context, state, notifier, isArabic),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    BuyerJourneyState state,
    BuyerJourneyNotifier notifier,
    bool isArabic,
  ) {
    if (state.viewStateMode == BuyerViewStateMode.loading) {
      return const BuyerLoadingStateView();
    }
    if (state.viewStateMode == BuyerViewStateMode.error) {
      return BuyerErrorStateView(
        title: isArabic
            ? 'تعذر تحميل بيانات رحلة المشتري'
            : 'Unable to load Buyer Journey',
        message: isArabic
            ? 'هذه معاينة لحالة الخطأ. اضغط إعادة المحاولة للعودة إلى البيانات التوضيحية.'
            : 'This is a preview of the error state. Tap retry to return to demo data.',
        onRetry: () => notifier.setViewStateMode(BuyerViewStateMode.normal),
      );
    }

    switch (state.activeSection) {
      case BuyerJourneySection.overview:
        return const BuyerOverviewTab();
      case BuyerJourneySection.saved:
        return const BuyerSavedListingsTab();
      case BuyerJourneySection.collections:
        return const BuyerCollectionsTab();
      case BuyerJourneySection.compare:
        return const BuyerComparisonTab();
    }
  }
}
