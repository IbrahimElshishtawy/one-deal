import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/app/app_localization.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/app_exception.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/conversations/presentation/providers/conversations_providers.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/listings/presentation/providers/listings_providers.dart';
import 'package:market_space/features/real_estate/presentation/pages/photo_gallery_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/request_inspection_page.dart';
import 'package:market_space/features/real_estate/data/repositories/real_estate_workflow_repository.dart';
import 'package:market_space/features/real_estate/offers/data/repositories/real_estate_offers_repository.dart';
import 'package:market_space/features/real_estate/requests/presentation/providers/property_requests_providers.dart';
import 'package:market_space/features/real_estate/domain/mappers/real_estate_listing_classifier.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_description_card.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_financial_summary_card.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_offer_sheet.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_project_inquiry_sheet.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_rental_request_sheet.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_details_hero.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_location_preview.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_specs_grid.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/property_upcoming_viewings_section.dart';

/// Real Estate Details Screen matching `Real Estate Details.png`.
/// Connected to `GET /listings/:id`, `POST /conversations`, `POST /listings/:id/contact`, and Favorites.
class RealEstateDetailsPage extends ConsumerWidget {
  final String listingId;
  final ListingItem? preloadedItem;

  const RealEstateDetailsPage({
    super.key,
    required this.listingId,
    this.preloadedItem,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final detailAsync = preloadedItem != null
        ? AsyncValue.data(preloadedItem!)
        : ref.watch(listingDetailsFamily(listingId));

    return detailAsync.when(
      loading: () => Scaffold(
        backgroundColor: DealOneTokens.pageBgOf(context),
        body: const SafeArea(child: ProductDetailSkeleton()),
      ),
      error: (err, _) {
        final isNotFound =
            err is NotFoundException ||
            err.toString().toLowerCase().contains('not found') ||
            err.toString().contains('404');
        return Scaffold(
          backgroundColor: DealOneTokens.pageBgOf(context),
          body: SafeArea(
            child: Column(
              children: [
                DealOneSubPageHeader(
                  title: isArabic ? 'تفاصيل العقار' : 'Property Details',
                ),
                Expanded(
                  child: isNotFound
                      ? DealOneEmptyStateView(
                          icon: Icons.home_work_outlined,
                          title: isArabic
                              ? 'هذا العقار غير متاح حالياً'
                              : 'Property Unavailable',
                          description: isArabic
                              ? 'ربما تم بيع العقار أو حذفه من قبل المعلن.'
                              : 'This property may have been removed or is no longer published.',
                          actionLabel: isArabic
                              ? 'تصفح عقارات أخرى'
                              : 'Browse Other Properties',
                          actionIcon: Icons.explore_outlined,
                          onAction: () => context.go(RouteNames.realEstate),
                        )
                      : DealOneErrorStateView(
                          error: err,
                          onRetry: () =>
                              ref.invalidate(listingDetailsFamily(listingId)),
                        ),
                ),
              ],
            ),
          ),
        );
      },
      data: (item) => _RealEstateDetailsBody(item: item),
    );
  }
}

class _RealEstateDetailsBody extends ConsumerWidget {
  final ListingItem item;

  const _RealEstateDetailsBody({required this.item});

  Future<void> _startConversation(BuildContext context, WidgetRef ref) async {
    if (!AuthActionGuard.requireAuth(context, ref)) return;
    final session = ref.read(sessionProvider);
    try {
      final conv = await ref
          .read(conversationsRepositoryProvider)
          .startOrGetConversation(item.id, currentUserId: session.userId);
      if (context.mounted) {
        context.push('/conversations/${conv.id}', extra: conv);
      }
    } catch (e) {
      // Fallback: reveal contact phone if user tries to chat on own listing or chat unavailable
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final l10n = AppLocalization.of(context);
    final favIds = ref.watch(favoriteIdsProvider);
    final isFav = favIds.contains(item.id);
    final isRent =
        item.listingKind.toLowerCase() == 'rent' ||
        item.categorySlug.contains('rent');
    final shortCode = item.id.length > 6
        ? item.id.substring(0, 6).toUpperCase()
        : item.id.toUpperCase();
    final categoryLabel = isArabic
        ? (item.categoryNameAr.isNotEmpty
              ? item.categoryNameAr
              : item.categoryNameEn)
        : (item.categoryNameEn.isNotEmpty
              ? item.categoryNameEn
              : item.categoryNameAr);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.fromLTRB(
            hPad,
            AppSpacing.sm,
            hPad,
            AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            border: Border(
              top: BorderSide(color: DealOneTokens.cardBorderOf(context)),
            ),
            boxShadow: DealOneTokens.cardShadow(context),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Advertiser Row matching `Real Estate Details.png`
              Row(
                children: [
                  DealOneAvatar(
                    imageUrl: item.sellerAvatarUrl,
                    fallbackText: item.sellerName,
                    size: 44,
                    isVerified: item.isVerified,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                item.sellerName.isNotEmpty
                                    ? item.sellerName
                                    : (isArabic ? 'المعلن' : 'Advertiser'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: DealOneTokens.textPrimaryOf(context),
                                ),
                              ),
                            ),
                            if (item.isVerified) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified_rounded,
                                size: 16,
                                color: DealOneTokens.successGreen,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: item.sellerType == 'individual'
                                    ? (isArabic ? 'مالك مباشر' : 'Direct Owner')
                                    : (isArabic
                                          ? 'شركة / مكتب معتمد'
                                          : 'Verified Agency'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: DealOneTokens.textSecondaryOf(context),
                                ),
                              ),
                              TextSpan(
                                text: isArabic
                                    ? '  •  متصل الآن'
                                    : '  •  Online',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: DealOneTokens.successGreen,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),

              // Dynamic Secondary Real Estate Workflow Action (Rent / Project / Sale)
              if (isRent) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('real_estate_rental_request_button'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: DealOneTokens.cardSurfaceOf(context),
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadii.md,
                      ),
                    ),
                    onPressed: () {
                      if (!ref.read(sessionProvider).isAuthenticated) {
                        context.push(RouteNames.login);
                        return;
                      }
                      RealEstateRentalRequestSheet.show(
                        context,
                        onSubmit: (payload) async {
                          try {
                            final result = await ref
                                .read(realEstateWorkflowRepositoryProvider)
                                .createRentalRequest(
                                  listingId: item.id,
                                  moveInDate: payload.moveInDate,
                                  leaseDurationMonths:
                                      payload.leaseDurationMonths,
                                  rentalAmount: item.price,
                                  notes: payload.notes,
                                  idempotencyKey:
                                      'rnt-${item.id}-${DateTime.now().millisecondsSinceEpoch}',
                                );
                            if (!context.mounted) return true;
                            final refCode = result['reference']?.toString();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isArabic
                                      ? 'تم إرسال طلب الإيجار${refCode != null ? ' ($refCode)' : ''}'
                                      : 'Rental request submitted${refCode != null ? ' ($refCode)' : ''}',
                                ),
                              ),
                            );
                            return true;
                          } on AppException catch (e) {
                            if (!context.mounted) return false;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.message)),
                            );
                            return false;
                          } catch (_) {
                            if (!context.mounted) return false;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isArabic
                                      ? 'تعذر إرسال طلب الإيجار حالياً'
                                      : 'Could not submit rental request',
                                ),
                              ),
                            );
                            return false;
                          }
                        },
                      );
                    },
                    icon: const Icon(Icons.key_outlined, size: 17),
                    label: Text(
                      isArabic ? 'طلب إيجار' : 'Rental Request',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ] else if (RealEstateListingClassifier.classifyListing(item) ==
                  RealEstateScenario.project) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('real_estate_payment_plan_button'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: DealOneTokens.cardSurfaceOf(context),
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadii.md,
                      ),
                    ),
                    onPressed: () {
                      if (!ref.read(sessionProvider).isAuthenticated) {
                        context.push(RouteNames.login);
                        return;
                      }
                      RealEstateProjectInquirySheet.show(
                        context,
                        onSubmit: (payload) async {
                          try {
                            final result = await ref
                                .read(realEstateWorkflowRepositoryProvider)
                                .createProjectInquiry(
                                  listingId: item.id,
                                  inquiryType: 'PAYMENT_PLAN_INQUIRY',
                                  preferredPlan: payload.preferredPlan,
                                  notes: payload.notes,
                                  idempotencyKey:
                                      'prj-${item.id}-${DateTime.now().millisecondsSinceEpoch}',
                                );
                            if (!context.mounted) return true;
                            final refCode = result['reference']?.toString();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isArabic
                                      ? 'تم إرسال طلب خطة السداد${refCode != null ? ' ($refCode)' : ''}'
                                      : 'Payment plan inquiry sent${refCode != null ? ' ($refCode)' : ''}',
                                ),
                              ),
                            );
                            return true;
                          } on AppException catch (e) {
                            if (!context.mounted) return false;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.message)),
                            );
                            return false;
                          } catch (_) {
                            if (!context.mounted) return false;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isArabic
                                      ? 'تعذر إرسال الطلب حالياً'
                                      : 'Could not send inquiry right now',
                                ),
                              ),
                            );
                            return false;
                          }
                        },
                      );
                    },
                    icon: const Icon(Icons.request_quote_outlined, size: 17),
                    label: Text(
                      isArabic ? 'طلب خطة سداد' : 'Request Payment Plan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('real_estate_submit_offer_button'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: DealOneTokens.cardSurfaceOf(context),
                      foregroundColor: Theme.of(context).colorScheme.primary,
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadii.md,
                      ),
                    ),
                    onPressed: () {
                      final allowed = ref.read(sessionProvider).isAuthenticated;
                      if (!allowed) {
                        context.push(RouteNames.login);
                        return;
                      }
                      RealEstateOfferSheet.show(
                        context,
                        currency: item.currency,
                        initialPrice: item.price,
                        onSubmit: (payload) async {
                          final idempotencyKey =
                              '${item.id}-${DateTime.now().millisecondsSinceEpoch}';
                          final months = (payload.installmentYears ?? 5) * 12;
                          final remaining = payload.isInstallment
                              ? (payload.proposedPrice -
                                      (payload.downPaymentAmount ?? 0))
                                  .clamp(0, double.infinity)
                              : 0.0;
                          try {
                            String? refCode;
                            try {
                              final wf = await ref
                                  .read(realEstateOffersRepositoryProvider)
                                  .submitPurchaseOffer({
                                    'listingId': item.id,
                                    'proposedPrice': payload.proposedPrice,
                                    'currency': item.currency,
                                    'paymentMethod': payload.paymentMethod,
                                    if (payload.isInstallment) ...{
                                      'downPayment': double.parse(
                                        (payload.downPaymentAmount ?? 0)
                                            .toStringAsFixed(2),
                                      ),
                                      'remainingAmount': double.parse(
                                        remaining.toStringAsFixed(2),
                                      ),
                                      'installmentCount': months,
                                      'installmentAmount': double.parse(
                                        (payload.estimatedMonthlyInstallment ??
                                                1)
                                            .toStringAsFixed(2),
                                      ),
                                      'paymentFrequency': 'MONTHLY',
                                    },
                                    if (payload.notes != null &&
                                        payload.notes!.isNotEmpty)
                                      'buyerNotes': payload.notes,
                                    'idempotencyKey': idempotencyKey,
                                  });
                              refCode = wf.reference;
                            } catch (_) {
                              // Fallback to existing /real-estate/workflows/offers
                              // if the new offers migration is not yet applied on the server.
                              final installmentNote = payload.isInstallment
                                  ? 'تقسيط: مقدم ${payload.downPaymentPercent}% (${payload.downPaymentAmount?.round() ?? 0}) - مدة ${payload.installmentYears} سنوات - قسط شهري تقريبي ${payload.estimatedMonthlyInstallment?.round() ?? 0}'
                                  : null;
                              final combinedNotes = [
                                ?installmentNote,
                                if (payload.notes != null &&
                                    payload.notes!.isNotEmpty)
                                  payload.notes!,
                              ].join(' | ');
                              final fallbackRes = await ref
                                  .read(realEstateWorkflowRepositoryProvider)
                                  .submitOffer(
                                    listingId: item.id,
                                    proposedPrice: payload.proposedPrice,
                                    paymentMethod: payload.paymentMethod,
                                    currency: item.currency,
                                    notes: combinedNotes.isEmpty
                                        ? null
                                        : combinedNotes,
                                    idempotencyKey: idempotencyKey,
                                  );
                              refCode = fallbackRes['reference']?.toString();
                            }
                            ref.invalidate(propertyRequestsProvider);
                            if (!context.mounted) return true;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isArabic
                                      ? 'تم إرسال عرض السعر بنجاح${refCode != null && refCode.isNotEmpty ? ' ($refCode)' : ''}'
                                      : 'Offer submitted${refCode != null && refCode.isNotEmpty ? ' ($refCode)' : ''}',
                                ),
                                action: SnackBarAction(
                                  label: isArabic ? 'عرض طلباتي' : 'My Requests',
                                  onPressed: () {
                                    if (context.mounted) {
                                      context.push(RouteNames.realEstateOrders);
                                    }
                                  },
                                ),
                              ),
                            );
                            return true;
                          } on AppException catch (e) {
                            if (!context.mounted) return false;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.message)),
                            );
                            return false;
                          } catch (_) {
                            if (!context.mounted) return false;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isArabic
                                      ? 'تعذر إرسال العرض حالياً'
                                      : 'Could not submit offer right now',
                                ),
                              ),
                            );
                            return false;
                          }
                        },
                      );
                    },
                    icon: const Icon(Icons.local_offer_outlined, size: 17),
                    label: Text(
                      isArabic ? 'تقديم عرض سعر' : 'Submit Price Offer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],

              // Dual Action Row: Primary "طلب معاينة" + Outlined "تحدث مع المعلن"
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('real_estate_request_inspection_button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DealOneTokens.navy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadii.md,
                        ),
                      ),
                      onPressed: () => context.push(
                        RouteNames.requestInspection,
                        extra: RequestInspectionArgs.fromListing(
                          item,
                          isArabic: isArabic,
                        ),
                      ),
                      icon: const Icon(
                        Icons.event_available_outlined,
                        size: 18,
                      ),
                      label: Text(
                        l10n.actionRequestViewing,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('real_estate_chat_seller_button'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: DealOneTokens.cardSurfaceOf(context),
                        foregroundColor: DealOneTokens.textPrimaryOf(context),
                        side: BorderSide(
                          color: DealOneTokens.cardBorderOf(context),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadii.md,
                        ),
                      ),
                      onPressed: () => _startConversation(context, ref),
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 17,
                      ),
                      label: Text(
                        isArabic ? 'تحدث مع المعلن' : 'Chat Seller',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: RealEstateDetailsHero(
              item: item,
              isFavorite: isFav,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(RouteNames.realEstate);
                }
              },
              onToggleFavorite: () => ref
                  .read(favoritesControllerProvider.notifier)
                  .toggleFavorite(item.id),
              onShare: () {
                Clipboard.setData(
                  ClipboardData(text: '${item.title} — #DL-$shortCode'),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isArabic
                          ? 'تم نسخ بيانات العقار للمشاركة'
                          : 'Property link copied to share',
                    ),
                  ),
                );
              },
              onOpenGallery: (idx) => context.push(
                '/real-estate/gallery/${item.id}',
                extra: PhotoGalleryArgs(listing: item, initialIndex: idx),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              AppSpacing.lg,
              hPad,
              AppSpacing.xxl,
            ),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category + Verified + Listing ID Row
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (categoryLabel.isNotEmpty)
                            _MetaTagPill(label: categoryLabel),
                          if (item.isVerified)
                            _MetaTagPill(
                              label: isArabic ? 'معاينة مؤكدة' : 'Verified',
                              icon: Icons.verified_outlined,
                            ),
                          Text(
                            isArabic
                                ? 'رقم الإعلان: #DL-$shortCode'
                                : 'Listing #DL-$shortCode',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // Title
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: context.isSmallPhone ? 19 : 22,
                          fontWeight: FontWeight.w900,
                          height: 1.3,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),

                      // Location Line
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 16,
                            color: DealOneTokens.amber,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              item.localizedLocation(isArabic ? 'ar' : 'en'),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Highlighted Price Card matching PNG
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: DealOneTokens.softTileBgOf(context),
                          borderRadius: AppRadii.lg,
                          border: Border.all(
                            color: DealOneTokens.cardBorderOf(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isRent
                                        ? (isArabic
                                              ? 'الإيجار الشهري'
                                              : 'Monthly Rent')
                                        : (isArabic
                                              ? 'السعر الإجمالي'
                                              : 'Total Price'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: DealOneTokens.textSecondaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  DealOneLivePriceText(
                                    listingId: item.id,
                                    cachedPrice: item.price,
                                    currency: item.currency,
                                    unitSuffix: isRent
                                        ? (isArabic ? 'شهرياً' : 'mo')
                                        : null,
                                    style: TextStyle(
                                      fontSize: context.isSmallPhone ? 20 : 23,
                                      fontWeight: FontWeight.w900,
                                      color: DealOneTokens.textPrimaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (item.isFeatured)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: DealOneTokens.amberTintOf(context),
                                  borderRadius: AppRadii.full,
                                  border: Border.all(
                                    color: DealOneTokens.amberBorder,
                                  ),
                                ),
                                child: Text(
                                  isArabic ? 'عرض مميز' : 'Featured',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: DealOneTokens.amber,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Key Specifications Grid
                      RealEstateSpecsGrid(attributes: item.attributes),
                      const SizedBox(height: AppSpacing.xl),

                      // Financial Summary Card (real attributes only)
                      RealEstateFinancialSummaryCard(
                        price: item.price,
                        currency: item.currency,
                        attributes: item.attributes,
                        isRent: isRent,
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Detailed Description Card
                      RealEstateDescriptionCard(description: item.description),
                      const SizedBox(height: AppSpacing.xl),

                      // Map Location Preview
                      RealEstateLocationPreview(
                        item: item,
                        onOpenMap: () =>
                            context.push(RouteNames.realEstateMap, extra: item),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Upcoming Live Property Viewings
                      PropertyUpcomingViewingsSection(propertyId: item.id),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaTagPill extends StatelessWidget {
  final String label;
  final IconData? icon;

  const _MetaTagPill({required this.label, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: DealOneTokens.softTileBgOf(context),
        borderRadius: AppRadii.sm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: DealOneTokens.textPrimaryOf(context)),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
