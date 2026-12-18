import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/real_estate/domain/models/real_estate_explore_models.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_home_page.dart';
import 'package:market_space/features/real_estate/presentation/providers/real_estate_explore_provider.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Explore Tab B — Projects & Approved Developers Hub.
///
/// Uses only verified backend providers and live real estate listings.
/// Never invents synthetic price averages, trends, or payment plans.
class RealEstateProjectsTab extends ConsumerStatefulWidget {
  final double topInset;

  const RealEstateProjectsTab({super.key, this.topInset = 0});

  @override
  ConsumerState<RealEstateProjectsTab> createState() =>
      _RealEstateProjectsTabState();
}

class _RealEstateProjectsTabState extends ConsumerState<RealEstateProjectsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _applyAreaFilterAndOpenHome(AreaPriceGuideEntry entry) async {
    final controller = ref.read(
      sectionHomeControllerProvider(RealEstateHomePage.sectionSlug).notifier,
    );
    final current = ref
        .read(sectionHomeControllerProvider(RealEstateHomePage.sectionSlug))
        .filters;
    final targetQuery = entry.areaName.isNotEmpty
        ? entry.areaName
        : entry.cityName;

    await controller.applyFilters(current.copyWith(searchQuery: targetQuery));
    if (mounted) {
      context.go(RouteNames.realEstate);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final bottomSafe = DealOneBottomNavTokens.safeScrollBottomPadding(context);

    final sectionState = ref.watch(
      sectionHomeControllerProvider(RealEstateHomePage.sectionSlug),
    );
    final developers = ref.watch(realEstateApprovedDevelopersProvider);
    final selectedDevId = ref.watch(realEstateSelectedDeveloperIdProvider);
    final priceGuide = ref.watch(realEstateAreaPriceGuideProvider(isArabic));
    final projects = ref.watch(realEstateProjectsProvider(isArabic));

    if (sectionState.isInitialLoading && sectionState.feed == null) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (sectionState.error != null && sectionState.feed == null) {
      return Padding(
        padding: EdgeInsets.only(top: widget.topInset, bottom: bottomSafe),
        child: DealOneErrorStateView(
          error: sectionState.error!,
          onRetry: () => ref
              .read(
                sectionHomeControllerProvider(
                  RealEstateHomePage.sectionSlug,
                ).notifier,
              )
              .loadInitial(forceRefresh: true),
        ),
      );
    }

    return RefreshIndicator(
      color: DealOneDesignColors.navy,
      onRefresh: () => ref
          .read(
            sectionHomeControllerProvider(
              RealEstateHomePage.sectionSlug,
            ).notifier,
          )
          .loadInitial(forceRefresh: true),
      child: ListView(
        key: const PageStorageKey<String>('real_estate_explore_projects_list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          0,
          widget.topInset + 12,
          0,
          bottomSafe,
        ),
        children: [
          // 1. Approved Developers Strip
          _TabSectionHeader(
            title: isArabic ? 'المطورون المعتمدون' : 'Approved Developers',
            subtitle: isArabic
                ? 'شركات ومكاتب عقارية موثقة فقط'
                : 'Verified companies & developers only',
            trailing: selectedDevId != null
                ? TextButton(
                    key: const Key('projects_clear_dev_filter_btn'),
                    onPressed: () =>
                        ref
                                .read(
                                  realEstateSelectedDeveloperIdProvider
                                      .notifier,
                                )
                                .state =
                            null,
                    child: Text(isArabic ? 'عرض الكل' : 'Show All'),
                  )
                : null,
          ),
          if (developers.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
              child: _InlineEmptyCard(
                icon: Icons.apartment_rounded,
                message: isArabic
                    ? 'لا يوجد مطورون معتمدون متاحون حالياً في هذه المنطقة.'
                    : 'No verified developers are available in this area yet.',
              ),
            )
          else
            SizedBox(
              height: 158,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: hPad),
                itemCount: developers.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final dev = developers[index];
                  final isSelected = selectedDevId == dev.id;
                  return _DeveloperCard(
                    developer: dev,
                    isSelected: isSelected,
                    onTap: () {
                      final notifier = ref.read(
                        realEstateSelectedDeveloperIdProvider.notifier,
                      );
                      notifier.state = isSelected ? null : dev.id;
                    },
                  );
                },
              ),
            ),

          const SizedBox(height: 18),

          // 2. Area Price Guide (computed strictly from real price & area_sqm)
          _TabSectionHeader(
            title: isArabic ? 'دليل أسعار المناطق' : 'Area Price Guide',
            subtitle: isArabic
                ? 'متوسط سعر المتر محسوب من الإعلانات الفعلية'
                : 'Avg price/m² derived strictly from live listings',
          ),
          if (priceGuide.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
              child: _InlineEmptyCard(
                icon: Icons.insights_outlined,
                message: isArabic
                    ? 'لا تتوفر بيانات سعر ومساحة كافية حالياً لحساب متوسط سعر المتر.'
                    : 'Not enough live price & area data to compute area averages yet.',
              ),
            )
          else
            SizedBox(
              height: 124,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: hPad),
                itemCount: priceGuide.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final entry = priceGuide[index];
                  return _AreaPriceCard(
                    entry: entry,
                    onTap: () => _applyAreaFilterAndOpenHome(entry),
                  );
                },
              ),
            ),

          const SizedBox(height: 18),

          // 3. Real Estate Projects Cards
          _TabSectionHeader(
            title: isArabic ? 'المشاريع العقارية' : 'Real Estate Projects',
            subtitle: projects.isNotEmpty
                ? (isArabic
                      ? '${projects.length} مشروع متاح'
                      : '${projects.length} projects available')
                : null,
          ),
          if (projects.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
              child: _InlineEmptyCard(
                icon: Icons.domain_disabled_outlined,
                message: selectedDevId != null
                    ? (isArabic
                          ? 'لا توجد مشاريع منشورة حالياً لهذا المطور.'
                          : 'No published projects found for this developer.')
                    : (isArabic
                          ? 'لا توجد مشاريع مطورين منشورة حالياً.'
                          : 'No developer projects are published yet.'),
              ),
            )
          else
            ...projects.map(
              (project) => Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
                child: _ProjectCard(
                  project: project,
                  onTap: () => context.push('/listings/${project.listingId}'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const _TabSectionHeader({
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hPad = context.horizontalScreenPadding;
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : DealOneDesignColors.navy,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMutedOf(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _DeveloperCard extends StatelessWidget {
  final SectionProviderItem developer;
  final bool isSelected;
  final VoidCallback onTap;

  const _DeveloperCard({
    required this.developer,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      key: Key('approved_developer_card_${developer.id}'),
      width: 158,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? DealOneTokens.amberWarm
              : (isDark
                    ? AppColors.darkBorder
                    : Colors.black.withValues(alpha: 0.08)),
          width: isSelected ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              DealOneAvatar(
                imageUrl: developer.logoUrl,
                fallbackText: developer.displayName,
                size: 38,
                isVerified: developer.isVerified,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      size: 12,
                      color: Color(0xFF10B981),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      isArabic ? 'معتمد' : 'Verified',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            developer.displayName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              height: 1.2,
              color: isDark
                  ? AppColors.darkTextPrimary
                  : DealOneDesignColors.navy,
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 30,
            child: OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                backgroundColor: isSelected
                    ? DealOneTokens.amberWarm
                    : Colors.transparent,
                foregroundColor: isSelected
                    ? Colors.white
                    : (isDark
                          ? AppColors.darkTextPrimary
                          : DealOneDesignColors.navy),
                side: BorderSide(
                  color: isSelected
                      ? DealOneTokens.amberWarm
                      : (isDark
                            ? AppColors.darkBorder
                            : DealOneDesignColors.navy.withValues(alpha: 0.25)),
                ),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                isSelected
                    ? (isArabic ? 'مُصفّى' : 'Filtered')
                    : (isArabic ? 'عرض المشاريع' : 'View Projects'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AreaPriceCard extends StatelessWidget {
  final AreaPriceGuideEntry entry;
  final VoidCallback onTap;

  const _AreaPriceCard({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formattedPerSqm = formatDealOnePrice(
      entry.avgPricePerSqm.roundToDouble(),
      isArabic: isArabic,
    );

    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key('area_price_card_${entry.areaKey}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 196,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 15,
                    color: DealOneTokens.amberWarm,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      entry.displayLocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : DealOneDesignColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                isArabic
                    ? '$formattedPerSqm / م²'
                    : '$formattedPerSqm / m²',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: DealOneDesignColors.amberPrice,
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.propertyTypeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                  ),
                  if (entry.trendPercent != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      entry.trendPercent! >= 0
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      size: 14,
                      color: entry.trendPercent! >= 0
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
                    ),
                    Text(
                      '${entry.trendPercent!.abs().toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: entry.trendPercent! >= 0
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                      ),
                    ),
                  ] else
                    Text(
                      isArabic
                          ? '${entry.sampleCount} إعلان'
                          : '${entry.sampleCount} ads',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final RealEstateProjectCardModel project;
  final VoidCallback onTap;

  const _ProjectCard({required this.project, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? AppColors.darkBorder
        : Colors.black.withValues(alpha: 0.08);
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : DealOneDesignColors.navy;

    return Container(
      key: Key('project_card_${project.listingId}'),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (project.imageUrl != null && project.imageUrl!.isNotEmpty)
                    AppNetworkImage(
                      imageUrl: project.imageUrl,
                      fit: BoxFit.cover,
                      fallbackIcon: Icons.apartment_rounded,
                    )
                  else
                    Container(
                      color: isDark
                          ? AppColors.darkSurfaceElevated
                          : DealOneTokens.softTileBg,
                      child: const Icon(
                        Icons.apartment_rounded,
                        size: 46,
                        color: DealOneTokens.navy,
                      ),
                    ),
                  if (project.projectStatus != null)
                    PositionedDirectional(
                      top: 10,
                      end: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: DealOneTokens.navy.withValues(alpha: 0.9),
                          borderRadius: AppRadii.full,
                        ),
                        child: Text(
                          project.projectStatus!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.projectName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.business_rounded,
                        size: 14,
                        color: DealOneTokens.amberWarm,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          project.developerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? const Color(0xFF93C5FD)
                                : DealOneDesignColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (project.location.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.textMutedOf(context),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            project.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (project.unitTypes.isNotEmpty ||
                      project.deliveryYear != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ...project.unitTypes.map(
                          (u) => _MetaChip(icon: Icons.home_outlined, label: u),
                        ),
                        if (project.deliveryYear != null)
                          _MetaChip(
                            icon: Icons.event_available_outlined,
                            label: isArabic
                                ? 'استلام ${project.deliveryYear}'
                                : 'Delivery ${project.deliveryYear}',
                          ),
                      ],
                    ),
                  ],
                  // Only show payment plan when REAL payment metadata exists.
                  if (project.hasPaymentPlan) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: DealOneTokens.amberWarm.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          if (project.downPayment != null)
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'مقدم: ${project.downPayment}'
                                    : 'Down: ${project.downPayment}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                          if (project.installmentDuration != null)
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'تقسيط: ${project.installmentDuration}'
                                    : 'Plan: ${project.installmentDuration}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceElevated
            : DealOneTokens.softTileBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textMutedOf(context)),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isDark
                  ? AppColors.darkTextPrimary
                  : DealOneDesignColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineEmptyCard extends StatelessWidget {
  final IconData icon;
  final String message;

  const _InlineEmptyCard({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.textMutedOf(context)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textMutedOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
