import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/accounts/presentation/providers/seller_category_permissions_provider.dart';
import 'package:market_space/features/seller_verification/application/providers/seller_verification_providers.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Displays Seller Verification status (reusing existing Seller Verification flow)
/// alongside all 6 Category Permissions with request/resubmit controls.
class SellerPermissionsSettingsPage extends ConsumerWidget {
  const SellerPermissionsSettingsPage({super.key});

  ({String label, Color color}) _statusStyle(
    SellerCategoryPermissionStatus status,
    bool isArabic,
  ) {
    switch (status) {
      case SellerCategoryPermissionStatus.approved:
        return (
          label: status.label(isArabic),
          color: DealOneTokens.successGreen,
        );
      case SellerCategoryPermissionStatus.pending:
        return (label: status.label(isArabic), color: DealOneTokens.amberWarm);
      case SellerCategoryPermissionStatus.rejected:
        return (label: status.label(isArabic), color: DealOneTokens.dangerRed);
      case SellerCategoryPermissionStatus.suspended:
        return (label: status.label(isArabic), color: Colors.deepOrange);
      case SellerCategoryPermissionStatus.notRequested:
        return (label: status.label(isArabic), color: Colors.blueGrey);
    }
  }

  Future<void> _requestCategory(
    BuildContext context,
    WidgetRef ref,
    SellerCategoryPermissionItem item,
  ) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final notesCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isArabic
              ? 'طلب صلاحية قسم ${item.labelAr}'
              : 'Request ${item.labelEn} Permission',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: TextField(
          controller: notesCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: isArabic
                ? 'ملاحظات أو وصف نشاطك في هذا القسم (اختياري)'
                : 'Notes about your activity in this category (optional)',
            border: const OutlineInputBorder(borderRadius: AppRadii.md),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: DealOneTokens.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isArabic ? 'إرسال الطلب' : 'Submit Request'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref
            .read(sellerCategoryPermissionsRepositoryProvider)
            .requestCategoryPermissions(
              categories: [item.categorySlug],
              notes: notesCtrl.text.trim().isEmpty
                  ? null
                  : notesCtrl.text.trim(),
            );
        ref.invalidate(sellerCategoryPermissionsProvider);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تم إرسال طلب صلاحية القسم للمراجعة'
                  : 'Category permission request submitted for review',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (err) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ErrorPresenter.present(err, isArabic: isArabic).message,
            ),
            backgroundColor: DealOneTokens.dangerRed,
          ),
        );
      }
    }
    notesCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final verificationAsync = ref.watch(sellerVerificationBadgeProvider);
    final permissionsAsync = ref.watch(sellerCategoryPermissionsProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          isArabic
              ? 'التوثيق وصلاحيات الأقسام'
              : 'Verification & Category Permissions',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(sellerVerificationBadgeProvider);
          ref.invalidate(sellerCategoryPermissionsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // 1. Seller Verification Summary Card
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: DealOneTokens.cardSurfaceOf(context),
                borderRadius: AppRadii.lg,
                border: Border.all(color: DealOneTokens.cardBorderOf(context)),
              ),
              child: verificationAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: DealOneDotLoader(dotSize: 8)),
                ),
                error: (err, _) => Text(
                  ErrorPresenter.present(err, isArabic: isArabic).message,
                ),
                data: (snap) => Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: DealOneTokens.successGreen.withValues(
                          alpha: 0.12,
                        ),
                        borderRadius: AppRadii.md,
                      ),
                      child: const Icon(
                        Icons.verified_user_rounded,
                        color: DealOneTokens.successGreen,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isArabic
                                ? 'حالة توثيق البائع'
                                : 'Seller Verification',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            snap?.sellerStatus.name.toUpperCase() ??
                                'NOT_SUBMITTED',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          context.push(RouteNames.sellerVerificationTracking),
                      child: Text(isArabic ? 'التفاصيل' : 'Details'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              isArabic ? 'صلاحيات الأقسام الستة' : 'Six Category Permissions',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isArabic
                  ? 'اعتماد حساب البائع لا يمنح صلاحية تلقائية لجميع الأقسام؛ اطلب الانضمام لكل قسم حسب نشاطك.'
                  : 'Seller approval does not automatically unlock all sections; request each category you operate in.',
              style: TextStyle(
                fontSize: 12,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            permissionsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: AppLoadingIndicator()),
              ),
              error: (err, _) => DealOneErrorStateView(
                error: err,
                onRetry: () =>
                    ref.invalidate(sellerCategoryPermissionsProvider),
              ),
              data: (summary) => Column(
                children: summary.permissions.map((cat) {
                  final style = _statusStyle(cat.status, isArabic);
                  final canRequest =
                      cat.status ==
                          SellerCategoryPermissionStatus.notRequested ||
                      cat.status == SellerCategoryPermissionStatus.rejected;
                  return Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: DealOneTokens.cardSurfaceOf(context),
                      borderRadius: AppRadii.md,
                      border: Border.all(
                        color: DealOneTokens.cardBorderOf(context),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isArabic ? cat.labelAr : cat.labelEn,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: DealOneTokens.textPrimaryOf(context),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: style.color.withValues(alpha: 0.13),
                                borderRadius: AppRadii.full,
                              ),
                              child: Text(
                                style.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: style.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (cat.reason != null &&
                            cat.reason!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${isArabic ? 'سبب الرفض: ' : 'Reason: '}${cat.reason!}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: DealOneTokens.dangerRed,
                            ),
                          ),
                        ],
                        if (canRequest) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: OutlinedButton(
                              onPressed: () =>
                                  _requestCategory(context, ref, cat),
                              child: Text(
                                cat.status ==
                                        SellerCategoryPermissionStatus.rejected
                                    ? (isArabic
                                          ? 'إعادة التقديم'
                                          : 'Resubmit Request')
                                    : (isArabic
                                          ? 'طلب الانضمام للقسم'
                                          : 'Request Access'),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
