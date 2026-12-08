import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

/// Bottom sheet showing authoritative rejection reason, admin moderation notes,
/// and full moderation decision history. Never fabricates a default reason.
class AdRejectionSheet extends ConsumerWidget {
  final SellerListingItemEntity ad;
  final VoidCallback onEditAndResubmit;

  const AdRejectionSheet({
    super.key,
    required this.ad,
    required this.onEditAndResubmit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final analytics = ref.watch(listingAnalyticsProvider(ad.id)).valueOrNull;
    final history = analytics?.moderationHistory ?? const [];
    final latestDecision = history.isNotEmpty ? history.first : null;
    final effectiveReason = ad.isAdminSuspended
        ? (ad.adminSuspensionReason?.trim().isNotEmpty == true
            ? ad.adminSuspensionReason!.trim()
            : latestDecision?.rejectionReason?.trim())
        : (ad.rejectionReason?.trim().isNotEmpty == true
            ? ad.rejectionReason!.trim()
            : latestDecision?.rejectionReason?.trim());
    final effectiveNotes = ad.moderationNotes?.trim().isNotEmpty == true
        ? ad.moderationNotes!.trim()
        : latestDecision?.adminNotes?.trim();
    final hasReason = effectiveReason != null && effectiveReason.isNotEmpty;
    final hasNotes = effectiveNotes != null && effectiveNotes.isNotEmpty;
    final decisionDate = (latestDecision?.createdAt ?? ad.updatedAt)?.toLocal();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: DealOneTokens.cardBorderOf(context),
                  borderRadius: AppRadii.full,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: DealOneTokens.dangerRed.withValues(alpha: 0.12),
                    borderRadius: AppRadii.md,
                  ),
                  child: const Icon(
                    Icons.report_problem_outlined,
                    color: DealOneTokens.dangerRed,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ad.isAdminSuspended
                            ? (isArabic
                                  ? 'إيقاف إداري للمنشور'
                                  : 'Admin Suspension Details')
                            : ad.isChangesRequired
                                ? (isArabic
                                      ? 'مطلوب تعديلات على الإعلان'
                                      : 'Changes Required')
                                : (isArabic
                                      ? 'سبب رفض الإعلان'
                                      : 'Rejection Details'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ad.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (hasReason) ...[
              _SectionBlock(
                title: isArabic ? 'سبب الرفض' : 'Rejection Reason',
                content: effectiveReason,
                accent: DealOneTokens.dangerRed,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (hasNotes) ...[
              _SectionBlock(
                title: isArabic ? 'ملاحظات الإدارة' : 'Admin Notes',
                content: effectiveNotes,
                accent: DealOneTokens.amberWarm,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (!hasReason && !hasNotes)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: DealOneTokens.softTileBgOf(context),
                  borderRadius: AppRadii.md,
                  border: Border.all(
                    color: DealOneTokens.cardBorderOf(context),
                  ),
                ),
                child: Text(
                  isArabic
                      ? 'لم يرفق الخادم نص سبب الرفض مع هذا الإعلان. يمكنك مراجعة بيانات الإعلان وتعديله ثم إعادة إرساله للمراجعة.'
                      : 'No rejection details were returned by the server for this advertisement. You can edit your ad and resubmit it for review.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ),
            if (decisionDate != null) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 14,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isArabic
                        ? 'تاريخ القرار: ${decisionDate.year}/${decisionDate.month.toString().padLeft(2, '0')}/${decisionDate.day.toString().padLeft(2, '0')}'
                        : 'Decision date: ${decisionDate.year}/${decisionDate.month.toString().padLeft(2, '0')}/${decisionDate.day.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                ],
              ),
            ],
            if (!ad.isAdminSuspended) ...[
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('rejection_edit_resubmit_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DealOneTokens.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadii.md,
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onEditAndResubmit();
                  },
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text(
                    isArabic
                        ? 'تعديل وإعادة الإرسال للمراجعة'
                        : 'Edit & Resubmit for Review',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionBlock extends StatelessWidget {
  final String title;
  final String content;
  final Color accent;

  const _SectionBlock({
    required this.title,
    required this.content,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: AppRadii.md,
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
