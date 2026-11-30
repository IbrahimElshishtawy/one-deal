import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Terms & Conditions page backed by `GET /legal/terms`.
class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalContentView(documentType: 'terms');
  }
}

/// Privacy Policy page backed by `GET /legal/privacy`.
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalContentView(documentType: 'privacy');
  }
}

class _LegalContentView extends ConsumerWidget {
  final String documentType;

  const _LegalContentView({required this.documentType});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final docAsync = ref.watch(legalDocumentProvider(documentType));

    final fallbackTitle = documentType == 'privacy'
        ? (isArabic ? 'سياسة الخصوصية' : 'Privacy Policy')
        : (isArabic ? 'الشروط والأحكام' : 'Terms & Conditions');

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: fallbackTitle,
              showBackButton: true,
            ),
            Expanded(
              child: docAsync.when(
                loading: () => const Center(child: DealOneDotLoader()),
                error: (err, _) => DealOneErrorStateView(
                  error: err,
                  onRetry: () =>
                      ref.invalidate(legalDocumentProvider(documentType)),
                ),
                data: (doc) {
                  final title = isArabic ? doc.titleAr : doc.titleEn;
                  final body = isArabic ? doc.bodyAr : doc.bodyEn;
                  final notice = isArabic ? doc.noticeAr : doc.noticeEn;
                  final updatedStr = doc.updatedAt != null
                      ? '${doc.updatedAt!.year}-${doc.updatedAt!.month.toString().padLeft(2, '0')}-${doc.updatedAt!.day.toString().padLeft(2, '0')}'
                      : null;

                  return RefreshIndicator(
                    color: DealOneTokens.navy,
                    onRefresh: () async =>
                        ref.invalidate(legalDocumentProvider(documentType)),
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        hPad,
                        AppSpacing.md,
                        hPad,
                        AppSpacing.xxxl,
                      ),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 640),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Document Version Header
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration:
                                      DealOneTokens.cardDecoration(context),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title.isNotEmpty
                                                  ? title
                                                  : fallbackTitle,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    DealOneTokens.textPrimaryOf(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              updatedStr != null
                                                  ? '${isArabic ? 'الإصدار:' : 'Version:'} ${doc.version} • ${isArabic ? 'آخر تحديث:' : 'Updated:'} $updatedStr'
                                                  : '${isArabic ? 'الإصدار:' : 'Version:'} ${doc.version}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color:
                                                    DealOneTokens.textSecondaryOf(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (doc.isOfficialContent
                                                  ? AppColors.successOf(context)
                                                  : AppColors.warningOf(
                                                      context,
                                                    ))
                                              .withValues(alpha: 0.14),
                                          borderRadius: AppRadii.full,
                                        ),
                                        child: Text(
                                          doc.isOfficialContent
                                              ? (isArabic ? 'معتمد' : 'Official')
                                              : (isArabic
                                                  ? 'بانتظار الاعتماد'
                                                  : 'Pending Approval'),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: doc.isOfficialContent
                                                ? AppColors.successOf(context)
                                                : AppColors.warningOf(context),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),

                                if (doc.requiresLegalApproval ||
                                    body == null ||
                                    body.trim().isEmpty)
                                  Container(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.isDark(context)
                                          ? AppColors.darkWarningTint
                                          : AppColors.warningTint,
                                      borderRadius: AppRadii.lg,
                                      border: Border.all(
                                        color: AppColors.warningOf(context)
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.gavel_rounded,
                                              color:
                                                  AppColors.warningOf(context),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                isArabic
                                                    ? 'المحتوى القانوني الرسمي قيد الاعتماد'
                                                    : 'Official Legal Content Pending Approval',
                                                style: TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: DealOneTokens
                                                      .textPrimaryOf(context),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          notice ??
                                              (isArabic
                                                  ? 'لم يتم نشر المستند الرسمي في نظام إدارة المحتوى بعد.'
                                                  : 'Official document has not been published in the CMS yet.'),
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            height: 1.6,
                                            color:
                                                DealOneTokens.textSecondaryOf(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    decoration:
                                        DealOneTokens.cardDecoration(context),
                                    child: SelectableText(
                                      body,
                                      style: TextStyle(
                                        fontSize: 14,
                                        height: 1.75,
                                        color: DealOneTokens.textPrimaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
