import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/ad_performance_sheet.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/ad_rejection_sheet.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/edit_ad_sheet.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/my_ad_card.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/my_ads_bulk_bar.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/my_ads_filter_bar.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/my_ads_header.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/my_ads_stats_bar.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Complete My Ads Management Hub inside Seller Center (`إعلاناتي`).
/// Backed by real backend endpoints via [myAdsControllerProvider]:
/// - `GET /seller-center/listings` (filters, search, pagination, server counts)
/// - `PATCH /listings/:id` (edit preserving existing data & media)
/// - `POST /listings/:id/submit` (submit/resubmit for admin moderation)
/// - `PATCH /listings/:id/status` (pause, resume, renew, archive)
/// - `PATCH /listings/:id/availability` (sold, rented, available)
/// - `DELETE /listings/:id` (soft-delete)
class SellerAdsTab extends ConsumerStatefulWidget {
  final MyAdsStatusFilter? initialFilter;

  const SellerAdsTab({super.key, this.initialFilter});

  @override
  ConsumerState<SellerAdsTab> createState() => _SellerAdsTabState();
}

class _SellerAdsTabState extends ConsumerState<SellerAdsTab> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (widget.initialFilter != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(myAdsControllerProvider.notifier)
            .setFilter(widget.initialFilter!);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 260) {
      ref.read(myAdsControllerProvider.notifier).loadMore();
    }
  }

  Future<void> _openCreateAd({SellerListingItemEntity? copyFrom}) async {
    final slug = (copyFrom != null && copyFrom.categorySlug.isNotEmpty)
        ? copyFrom.categorySlug
        : 'real-estate';
    final kind = copyFrom?.listingKind ?? 'sale';
    final route = RouteNames.createListingFor(slug, listingKind: kind);

    // Safe draft payload for Copy Advertisement: excludes old ID, status, and sensitive fields.
    final extra = copyFrom == null
        ? null
        : <String, dynamic>{
            'copyDraft': <String, dynamic>{
              'title': copyFrom.title,
              'description': copyFrom.description ?? '',
              'price': copyFrom.price,
              'listingKind': copyFrom.listingKind,
            },
          };

    await context.push(route, extra: extra);
    if (mounted) {
      await ref.read(myAdsControllerProvider.notifier).refreshAll();
    }
  }

  Future<bool> _confirmDialog({
    required String title,
    required String message,
    required String confirmLabel,
    bool isDanger = false,
  }) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: isDanger
                  ? DealOneTokens.dangerRed
                  : DealOneTokens.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? DealOneTokens.dangerRed : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openEditSheet(
    SellerListingItemEntity ad, {
    bool defaultResubmit = false,
  }) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final result = await showModalBottomSheet<EditAdResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => EditAdSheet(ad: ad, defaultResubmit: defaultResubmit),
    );
    if (result == null || !mounted) return;

    try {
      await ref
          .read(myAdsControllerProvider.notifier)
          .updateListingDetails(
            ad.id,
            title: result.title,
            description: result.description,
            price: result.price,
            resubmitAfterEdit: result.resubmitForReview,
          );
      _showSnack(
        result.resubmitForReview
            ? (isArabic
                  ? 'تم حفظ التعديلات وإرسال الإعلان للمراجعة'
                  : 'Changes saved and submitted for review')
            : (isArabic ? 'تم حفظ التعديلات بنجاح' : 'Changes saved'),
      );
    } catch (err) {
      if (!mounted) return;
      _showSnack(
        ErrorPresenter.present(err, isArabic: isArabic).message,
        isError: true,
      );
    }
  }

  Future<void> _openRejectionSheet(SellerListingItemEntity ad) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AdRejectionSheet(
        ad: ad,
        onEditAndResubmit: () => _openEditSheet(ad, defaultResubmit: true),
      ),
    );
  }

  Future<void> _openPerformanceSheet(SellerListingItemEntity ad) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AdPerformanceSheet(ad: ad),
    );
  }

  Future<void> _handleAction(
    SellerListingItemEntity ad,
    MyAdAction action,
  ) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final controller = ref.read(myAdsControllerProvider.notifier);

    try {
      switch (action) {
        case MyAdAction.viewDetails:
          await context.push('/listings/${ad.id}');
        case MyAdAction.viewPerformance:
          await _openPerformanceSheet(ad);
        case MyAdAction.viewRejection:
          await _openRejectionSheet(ad);
        case MyAdAction.edit:
          await _openEditSheet(ad);
        case MyAdAction.submitForReview:
          await controller.submitForModeration(ad.id);
          _showSnack(
            isArabic
                ? 'تم إرسال الإعلان للمراجعة من الإدارة'
                : 'Advertisement submitted for review',
          );
        case MyAdAction.pause:
          await controller.pauseAd(ad.id);
          _showSnack(
            isArabic ? 'تم إيقاف الإعلان مؤقتاً' : 'Advertisement paused',
          );
        case MyAdAction.resume:
          await controller.resumeAd(ad.id);
          _showSnack(
            isArabic ? 'تم إعادة نشر الإعلان' : 'Advertisement resumed',
          );
        case MyAdAction.renew:
          await controller.renewAd(ad.id);
          _showSnack(
            isArabic ? 'تم تجديد الإعلان بنجاح' : 'Advertisement renewed',
          );
        case MyAdAction.archive:
          final ok = await _confirmDialog(
            title: isArabic ? 'أرشفة الإعلان' : 'Archive Advertisement',
            message: isArabic
                ? 'هل تريد أرشفة "${ad.title}"؟ لن يظهر الإعلان للعامة بعد الأرشفة.'
                : 'Archive "${ad.title}"? It will no longer be visible to buyers.',
            confirmLabel: isArabic ? 'أرشفة' : 'Archive',
          );
          if (!ok) return;
          await controller.archiveAd(ad.id);
          _showSnack(isArabic ? 'تمت أرشفة الإعلان' : 'Advertisement archived');
        case MyAdAction.markSoldOrRented:
          final target = MyAdLifecycleRules.soldOrRentedTarget(ad);
          await controller.updateAvailability(ad.id, target);
          _showSnack(
            target == 'rented'
                ? (isArabic ? 'تم تحديد الإعلان كمؤجر' : 'Marked as Rented')
                : (isArabic ? 'تم تحديد الإعلان كمباع' : 'Marked as Sold'),
          );
        case MyAdAction.markAvailable:
          await controller.updateAvailability(ad.id, 'available');
          _showSnack(
            isArabic ? 'تم تحديد الإعلان كمتاح' : 'Marked as Available',
          );
        case MyAdAction.duplicateAsDraft:
          await controller.duplicateAd(ad.id);
          _showSnack(
            isArabic
                ? 'تم نسخ الإعلان كمسودة جديدة بنجاح'
                : 'Advertisement copied as a new draft',
          );
        case MyAdAction.delete:
          final ok = await _confirmDialog(
            title: ad.isDraft
                ? (isArabic ? 'حذف المسودة' : 'Delete Draft')
                : (isArabic ? 'حذف الإعلان' : 'Delete Advertisement'),
            message: isArabic
                ? 'هل أنت متأكد من حذف "${ad.title}"؟ لا يمكن التراجع عن هذا الإجراء.'
                : 'Are you sure you want to delete "${ad.title}"? This cannot be undone.',
            confirmLabel: isArabic ? 'حذف' : 'Delete',
            isDanger: true,
          );
          if (!ok) return;
          await controller.deleteAd(ad.id);
          _showSnack(
            ad.isDraft
                ? (isArabic ? 'تم حذف المسودة' : 'Draft deleted')
                : (isArabic ? 'تم حذف الإعلان' : 'Advertisement deleted'),
          );
      }
    } catch (err) {
      if (!mounted) return;
      _showSnack(
        ErrorPresenter.present(err, isArabic: isArabic).message,
        isError: true,
      );
    }
  }

  Future<void> _handleBulkArchive() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.read(myAdsControllerProvider);
    final count = state.selectedArchivableCount;
    if (count == 0) return;

    final ok = await _confirmDialog(
      title: isArabic ? 'أرشفة الإعلانات المحددة' : 'Archive Selected Ads',
      message: isArabic
          ? 'سيتم أرشفة $count إعلان وإخفاؤها عن المشترين. هل تريد المتابعة؟'
          : '$count advertisements will be archived and hidden from buyers. Continue?',
      confirmLabel: isArabic ? 'أرشفة ($count)' : 'Archive ($count)',
    );
    if (!ok || !mounted) return;

    final res = await ref
        .read(myAdsControllerProvider.notifier)
        .bulkArchiveSelected();
    if (!mounted) return;
    _showSnack(
      isArabic
          ? 'تمت أرشفة ${res.succeeded} إعلان${res.failed > 0 ? ' (فشل ${res.failed})' : ''}'
          : 'Archived ${res.succeeded} ads${res.failed > 0 ? ' (${res.failed} failed)' : ''}',
      isError: res.succeeded == 0 && res.failed > 0,
    );
  }

  Future<void> _handleBulkDeleteDrafts() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.read(myAdsControllerProvider);
    final count = state.selectedDraftCount;
    if (count == 0) return;

    final ok = await _confirmDialog(
      title: isArabic ? 'حذف المسودات المحددة' : 'Delete Selected Drafts',
      message: isArabic
          ? 'سيتم حذف $count مسودة نهائياً. هل تريد المتابعة؟'
          : '$count drafts will be deleted. Continue?',
      confirmLabel: isArabic ? 'حذف ($count)' : 'Delete ($count)',
      isDanger: true,
    );
    if (!ok || !mounted) return;

    final res = await ref
        .read(myAdsControllerProvider.notifier)
        .bulkDeleteSelectedDrafts();
    if (!mounted) return;
    _showSnack(
      isArabic
          ? 'تم حذف ${res.succeeded} مسودة${res.failed > 0 ? ' (فشل ${res.failed})' : ''}'
          : 'Deleted ${res.succeeded} drafts${res.failed > 0 ? ' (${res.failed} failed)' : ''}',
      isError: res.succeeded == 0 && res.failed > 0,
    );
  }

  ({IconData icon, String title, String description, bool showCreateCta})
  _emptyStateForFilter(
    MyAdsStatusFilter filter,
    String searchQuery,
    bool isArabic,
  ) {
    if (searchQuery.trim().isNotEmpty) {
      return (
        icon: Icons.search_off_rounded,
        title: isArabic ? 'لا توجد نتائج مطابقة' : 'No Matching Ads',
        description: isArabic
            ? 'جرّب البحث بعنوان آخر أو برقم الإعلان الصحيح.'
            : 'Try searching with a different title or listing ID.',
        showCreateCta: false,
      );
    }

    switch (filter) {
      case MyAdsStatusFilter.published:
        return (
          icon: Icons.campaign_outlined,
          title: isArabic ? 'لا توجد إعلانات منشورة' : 'No Published Ads',
          description: isArabic
              ? 'ستظهر هنا إعلاناتك بمجرد اعتمادها من الإدارة ونشرها.'
              : 'Your ads will appear here once approved and published.',
          showCreateCta: true,
        );
      case MyAdsStatusFilter.pending:
        return (
          icon: Icons.hourglass_empty_rounded,
          title: isArabic
              ? 'لا توجد إعلانات تحت المراجعة'
              : 'No Ads Pending Review',
          description: isArabic
              ? 'عند إرسال إعلان جديد أو تعديل إعلان منشور سيظهر هنا حتى تتم مراجعته.'
              : 'Newly submitted ads will appear here while awaiting admin review.',
          showCreateCta: false,
        );
      case MyAdsStatusFilter.draft:
        return (
          icon: Icons.edit_note_rounded,
          title: isArabic ? 'لا توجد مسودات' : 'No Drafts',
          description: isArabic
              ? 'يمكنك حفظ أي إعلان كمسودة والعودة لإكماله لاحقاً.'
              : 'You can save any listing as a draft and finish it later.',
          showCreateCta: true,
        );
      case MyAdsStatusFilter.rejected:
        return (
          icon: Icons.verified_outlined,
          title: isArabic ? 'لا توجد إعلانات مرفوضة' : 'No Rejected Ads',
          description: isArabic
              ? 'ممتاز! جميع إعلاناتك ملتزمة بسياسات المنصة.'
              : 'Great! None of your advertisements are currently rejected.',
          showCreateCta: false,
        );
      case MyAdsStatusFilter.archived:
        return (
          icon: Icons.archive_outlined,
          title: isArabic ? 'لا توجد إعلانات مؤرشفة' : 'No Archived Ads',
          description: isArabic
              ? 'الإعلانات التي تقوم بأرشفتها ستظهر هنا للرجوع إليها.'
              : 'Advertisements you archive will appear here for reference.',
          showCreateCta: false,
        );
      case MyAdsStatusFilter.expired:
        return (
          icon: Icons.event_available_rounded,
          title: isArabic ? 'لا توجد إعلانات منتهية' : 'No Expired Ads',
          description: isArabic
              ? 'لا توجد لديك إعلانات منتهية الصلاحية حالياً.'
              : 'You have no expired advertisements right now.',
          showCreateCta: false,
        );
      case MyAdsStatusFilter.all:
        return (
          icon: Icons.campaign_outlined,
          title: isArabic ? 'لا توجد إعلانات بعد' : 'No Advertisements Yet',
          description: isArabic
              ? 'أضف إعلانك الأول للبدء في تلقي استفسارات المشترين.'
              : 'Create your first advertisement to start receiving buyer inquiries.',
          showCreateCta: true,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(myAdsControllerProvider);
    final controller = ref.read(myAdsControllerProvider.notifier);
    final visibleItems = state.visibleItems;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: DealOneTokens.navy,
            onRefresh: controller.refreshAll,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: MyAdsHeader(
                    totalAds: state.counts.isLoaded
                        ? state.counts.all
                        : state.total,
                    isLoadingCounts:
                        state.isLoadingCounts && !state.counts.isLoaded,
                    isSelectionMode: state.isSelectionMode,
                    onCreateAd: () => _openCreateAd(),
                    onToggleSelectionMode: controller.toggleSelectionMode,
                  ),
                ),
                SliverToBoxAdapter(
                  child: MyAdsStatsBar(
                    counts: state.counts,
                    isLoading: state.isLoadingCounts,
                    activeFilter: state.filter,
                    onSelectFilter: controller.setFilter,
                  ),
                ),
                SliverToBoxAdapter(
                  child: MyAdsFilterBar(
                    searchController: _searchController,
                    selectedFilter: state.filter,
                    selectedSort: state.sort,
                    counts: state.counts,
                    onSearchChanged: controller.setSearchQuery,
                    onFilterSelected: controller.setFilter,
                    onSortSelected: controller.setSort,
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.sm),
                ),
                if (state.isLoadingInitial)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: AppLoadingIndicator()),
                  )
                else if (state.error != null && visibleItems.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: DealOneEmptyStateView(
                        icon: Icons.cloud_off_rounded,
                        title: isArabic
                            ? 'تعذر تحميل الإعلانات'
                            : 'Failed to load advertisements',
                        description: ErrorPresenter.present(
                          state.error!,
                          isArabic: isArabic,
                        ).message,
                        actionLabel: isArabic ? 'إعادة المحاولة' : 'Retry',
                        actionIcon: Icons.refresh_rounded,
                        onAction: () => controller.refreshAll(),
                      ),
                    ),
                  )
                else if (visibleItems.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Builder(
                      builder: (_) {
                        final empty = _emptyStateForFilter(
                          state.filter,
                          state.searchQuery,
                          isArabic,
                        );
                        return DealOneEmptyStateView(
                          icon: empty.icon,
                          title: empty.title,
                          description: empty.description,
                          actionLabel: empty.showCreateCta
                              ? (isArabic ? 'إضافة إعلان' : 'Create Ad')
                              : null,
                          actionIcon: empty.showCreateCta
                              ? Icons.add_rounded
                              : null,
                          onAction: empty.showCreateCta
                              ? () => _openCreateAd()
                              : null,
                        );
                      },
                    ),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    sliver: SliverList.separated(
                      itemCount: visibleItems.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final ad = visibleItems[index];
                        return MyAdCard(
                          ad: ad,
                          isBusy: state.busyListingIds.contains(ad.id),
                          isSelectionMode: state.isSelectionMode,
                          isSelected: state.selectedIds.contains(ad.id),
                          onTap: () {
                            if (ad.isRejected) {
                              _openRejectionSheet(ad);
                            } else if (ad.isPublished) {
                              context.push('/listings/${ad.id}');
                            } else {
                              _openPerformanceSheet(ad);
                            }
                          },
                          onToggleSelect: () =>
                              controller.toggleSelected(ad.id),
                          onAction: (action) => _handleAction(ad, action),
                        );
                      },
                    ),
                  ),
                  if (state.isLoadingMore)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(child: DealOneDotLoader(dotSize: 8)),
                      ),
                    )
                  else
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ],
            ),
          ),
        ),
        if (state.isSelectionMode)
          MyAdsBulkBar(
            selectedCount: state.selectedIds.length,
            archivableCount: state.selectedArchivableCount,
            draftCount: state.selectedDraftCount,
            isRunning: state.isBulkActionRunning,
            onArchiveSelected: _handleBulkArchive,
            onDeleteDrafts: _handleBulkDeleteDrafts,
            onCancel: controller.clearSelection,
          ),
      ],
    );
  }
}
