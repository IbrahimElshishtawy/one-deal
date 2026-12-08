import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/controllers/seller_listing_action_handler.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_action_bottom_sheet_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_card_parts.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_states_widgets.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Seller-owned listing detail page backed by `GET /seller-center/listings/:id`.
///
/// Works for every lifecycle status (draft, pending, rejected, paused, sold,
/// expired, archived, admin-suspended) — unlike the public detail screen which
/// only shows published listings. Lives inside the Seller Center shell branch,
/// so popping returns to My Listings with filters/scroll intact.
class SellerListingDetailPage extends ConsumerWidget {
  final String listingId;

  const SellerListingDetailPage({super.key, required this.listingId});

  String _fmtDate(DateTime? dt) {
    if (dt == null) return '-';
    final l = dt.toLocal();
    return '${l.year}/${l.month.toString().padLeft(2, '0')}/${l.day.toString().padLeft(2, '0')}';
  }

  Future<void> _runAction(
    BuildContext context,
    WidgetRef ref,
    SellerListingItemEntity ad,
    MyAdAction action,
  ) async {
    final handler = SellerListingActionHandler(context: context, ref: ref);
    final outcome = await handler.handle(ad, action);
    if (!context.mounted) return;
    if (outcome == SellerListingActionOutcome.deleted) {
      context.pop(true);
    } else if (outcome == SellerListingActionOutcome.updated) {
      ref.invalidate(sellerListingDetailProvider(listingId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final async = ref.watch(sellerListingDetailProvider(listingId));

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        title: Text(isArabic ? 'تفاصيل المنشور' : 'Listing Details'),
        actions: [
          IconButton(
            tooltip: isArabic ? 'تحديث' : 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                ref.invalidate(sellerListingDetailProvider(listingId)),
          ),
        ],
      ),
      body: async.when(
        loading: () => const ListingLoadingWidget(itemCount: 2),
        error: (err, _) => ListingErrorWidget(
          message: ErrorPresenter.present(err, isArabic: isArabic).message,
          onRetry: () => ref.invalidate(sellerListingDetailProvider(listingId)),
        ),
        data: (detail) {
          final ad = detail.listing;
          final alert = ad.isAdminSuspended
              ? ad.adminSuspensionReason
              : (ad.isRejected
                  ? (ad.rejectionReason ?? ad.moderationNotes)
                  : null);

          return RefreshIndicator(
            onRefresh: () async =>
                ref.refresh(sellerListingDetailProvider(listingId).future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              children: [
                _Gallery(media: detail.media, fallbackUrl: ad.thumbnailUrl),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ListingStatusBadgeWidget(listing: ad),
                    Text(
                      '#${ad.id.length > 8 ? ad.id.substring(0, 8) : ad.id}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ListingTitleWidget(listing: ad),
                const SizedBox(height: 8),
                ListingPriceWidget(price: ad.price, currency: ad.currency),
                if (alert != null && alert.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _AlertBox(
                    title: ad.isAdminSuspended
                        ? (isArabic ? 'سبب الإيقاف الإداري' : 'Admin suspension reason')
                        : (isArabic ? 'سبب الرفض' : 'Rejection reason'),
                    message: alert,
                  ),
                ],
                const SizedBox(height: 14),
                _Section(
                  title: isArabic ? 'الإحصائيات' : 'Statistics',
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _StatTile(
                        icon: Icons.visibility_outlined,
                        label: isArabic ? 'مشاهدات' : 'Views',
                        value: '${ad.viewsCount}',
                      ),
                      _StatTile(
                        icon: Icons.favorite_border_rounded,
                        label: isArabic ? 'مفضلة' : 'Favorites',
                        value: '${ad.favoritesCount}',
                      ),
                      _StatTile(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: isArabic ? 'استفسارات' : 'Inquiries',
                        value: '${ad.inquiriesCount}',
                      ),
                      _StatTile(
                        icon: Icons.phone_outlined,
                        label: isArabic ? 'كشف الرقم' : 'Contacts',
                        value: '${ad.contactRevealsCount}',
                      ),
                      if (detail.viewingsCount > 0)
                        _StatTile(
                          icon: Icons.event_outlined,
                          label: isArabic ? 'معاينات' : 'Viewings',
                          value: '${detail.viewingsCount}',
                        ),
                      _StatTile(
                        icon: Icons.verified_outlined,
                        label: isArabic ? 'اكتمال البيانات' : 'Completeness',
                        value: '${ad.completenessScore}%',
                      ),
                    ],
                  ),
                ),
                _Section(
                  title: isArabic ? 'التواريخ' : 'Dates',
                  child: Column(
                    children: [
                      _InfoRow(
                        label: isArabic ? 'تاريخ النشر' : 'Created',
                        value: _fmtDate(ad.createdAt),
                      ),
                      _InfoRow(
                        label: isArabic ? 'آخر تحديث' : 'Last updated',
                        value: _fmtDate(ad.updatedAt),
                      ),
                      _InfoRow(
                        label: isArabic ? 'ينتهي في' : 'Expires',
                        value: _fmtDate(ad.expiresAt),
                      ),
                    ],
                  ),
                ),
                if ((ad.description ?? '').trim().isNotEmpty)
                  _Section(
                    title: isArabic ? 'الوصف' : 'Description',
                    child: Text(
                      ad.description!,
                      style: const TextStyle(fontSize: 13.5, height: 1.5),
                    ),
                  ),
                if (detail.moderationHistory.isNotEmpty)
                  _Section(
                    title: isArabic ? 'سجل المراجعة' : 'Moderation history',
                    child: Column(
                      children: detail.moderationHistory.map((h) {
                        final note = (h['rejectionReason'] ?? h['adminNotes'])
                            ?.toString();
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.history_rounded, size: 18),
                          title: Text(
                            h['decision']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: note == null || note.isEmpty
                              ? null
                              : Text(note),
                          trailing: Text(
                            _fmtDate(DateTime.tryParse(
                              h['createdAt']?.toString() ?? '',
                            )),
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: async.maybeWhen(
        data: (detail) {
          final ad = detail.listing;
          final actions = MyAdLifecycleRules.availableActionsFor(ad)
              .where((a) => a != MyAdAction.viewDetails)
              .toList();
          if (actions.isEmpty) return null;
          final primary = _primaryAction(actions);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  if (primary != null)
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: DealOneTokens.navy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        onPressed: () => _runAction(context, ref, ad, primary),
                        child: Text(_primaryLabel(primary, ad, isArabic)),
                      ),
                    ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 14,
                      ),
                    ),
                    onPressed: () async {
                      final picked = await ListingActionBottomSheetWidget.show(
                        context,
                        listing: ad,
                      );
                      if (picked == null || !context.mounted) return;
                      if (picked == MyAdAction.viewDetails) return;
                      await _runAction(context, ref, ad, picked);
                    },
                    icon: const Icon(Icons.more_horiz_rounded),
                    label: Text(isArabic ? 'المزيد' : 'More'),
                  ),
                ],
              ),
            ),
          );
        },
        orElse: () => null,
      ),
    );
  }

  MyAdAction? _primaryAction(List<MyAdAction> actions) {
    const priority = [
      MyAdAction.submitForReview,
      MyAdAction.renew,
      MyAdAction.resume,
      MyAdAction.edit,
      MyAdAction.viewRejection,
    ];
    for (final p in priority) {
      if (actions.contains(p)) return p;
    }
    return null;
  }

  String _primaryLabel(
    MyAdAction action,
    SellerListingItemEntity ad,
    bool ar,
  ) {
    switch (action) {
      case MyAdAction.submitForReview:
        return ar ? 'إرسال للمراجعة' : 'Submit for Review';
      case MyAdAction.renew:
        return ar ? 'تجديد المنشور' : 'Renew Listing';
      case MyAdAction.resume:
        return ar ? 'إعادة التفعيل' : 'Activate';
      case MyAdAction.edit:
        return ar ? 'تعديل المنشور' : 'Edit Listing';
      case MyAdAction.viewRejection:
        return ad.isAdminSuspended
            ? (ar ? 'سبب الإيقاف' : 'Suspension Reason')
            : (ar ? 'سبب الرفض' : 'Rejection Reason');
      default:
        return '';
    }
  }
}

class _Gallery extends StatelessWidget {
  final List<SellerListingMediaItem> media;
  final String? fallbackUrl;

  const _Gallery({required this.media, this.fallbackUrl});

  @override
  Widget build(BuildContext context) {
    final urls = media
        .where((m) => m.mediaType == 'image' && m.publicUrl.isNotEmpty)
        .map((m) => m.publicUrl)
        .toList();
    if (urls.isEmpty && fallbackUrl != null) urls.add(fallbackUrl!);
    if (urls.isEmpty) {
      return Container(
        height: 180,
        decoration: BoxDecoration(
          color: DealOneTokens.cardBorderOf(context).withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(child: Icon(Icons.image_outlined, size: 42)),
      );
    }
    return SizedBox(
      height: 210,
      child: PageView.builder(
        itemCount: urls.length,
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AppNetworkImage(imageUrl: urls[i], fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: DealOneTokens.navy.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: DealOneTokens.navy),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _AlertBox extends StatelessWidget {
  final String title;
  final String message;

  const _AlertBox({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DealOneTokens.dangerRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: DealOneTokens.dangerRed.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: DealOneTokens.dangerRed,
            ),
          ),
          const SizedBox(height: 4),
          Text(message, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}
