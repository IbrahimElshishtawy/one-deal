import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/presentation/widgets/legal/legal_content_section_card.dart';
import 'package:market_space/features/settings/presentation/widgets/legal/legal_version_meta_card.dart';
import 'package:market_space/features/settings/presentation/widgets/legal/related_legal_document_link.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalContentView(documentType: 'terms');
  }
}

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _LegalContentView(documentType: 'privacy');
  }
}

class _LegalContentView extends ConsumerStatefulWidget {
  final String documentType;

  const _LegalContentView({required this.documentType});

  @override
  ConsumerState<_LegalContentView> createState() => _LegalContentViewState();
}

class _LegalContentViewState extends ConsumerState<_LegalContentView> {
  late String _activeDocType;

  @override
  void initState() {
    super.initState();
    _activeDocType = widget.documentType;
  }

  List<(String, String)> _parseOfficialSections(
    String rawBody,
    String fallbackHeading,
  ) {
    final normalized = rawBody.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return const [];

    final lines = normalized.split('\n');
    final sections = <(String, String)>[];
    String currentHeading = fallbackHeading;
    final buffer = StringBuffer();

    void flush() {
      final text = buffer.toString().trim();
      if (text.isNotEmpty) {
        sections.add((currentHeading, text));
      }
      buffer.clear();
    }

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('## ') || trimmed.startsWith('# ')) {
        flush();
        currentHeading = trimmed.replaceFirst(RegExp(r'^#+\s*'), '');
      } else {
        buffer.writeln(line);
      }
    }
    flush();
    return sections;
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final docAsync = ref.watch(legalDocumentProvider(_activeDocType));
    final isTerms = _activeDocType == 'terms';
    final fallbackTitle = isTerms
        ? (isArabic ? 'الشروط والأحكام' : 'Terms & Conditions')
        : (isArabic ? 'سياسة الخصوصية' : 'Privacy Policy');

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'الشروط والخصوصية' : 'Terms & Privacy',
              showBackButton: true,
            ),
            // Official Security Banner + Segmented Switcher matching `Terms of Use.png` & `Privacy Policy.png`
            Padding(
              padding: EdgeInsets.fromLTRB(hPad, 0, hPad, AppSpacing.sm),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: DealOneTokens.cardDecoration(context),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(
                                color: DealOneTokens.navy,
                                borderRadius: AppRadii.md,
                              ),
                              child: const Icon(
                                Icons.verified_user_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isArabic
                                        ? 'معايير أمان معتمدة'
                                        : 'Certified Security Standards',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: DealOneTokens.textPrimaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    isArabic
                                        ? 'حماية وتشفير وفق الضوابط المعتمدة'
                                        : 'Protected & encrypted under platform compliance',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: DealOneTokens.textSecondaryOf(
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
                              decoration: const BoxDecoration(
                                color: DealOneTokens.navy,
                                borderRadius: AppRadii.full,
                              ),
                              child: Text(
                                isArabic ? 'رسمي' : 'Official',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.all(4),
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
                              child: _LegalSegmentTab(
                                label: isArabic
                                    ? 'سياسة الخصوصية'
                                    : 'Privacy Policy',
                                icon: Icons.shield_outlined,
                                selected: !isTerms,
                                onTap: () =>
                                    setState(() => _activeDocType = 'privacy'),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: _LegalSegmentTab(
                                label: isArabic
                                    ? 'شروط الاستخدام'
                                    : 'Terms of Use',
                                icon: Icons.gavel_rounded,
                                selected: isTerms,
                                onTap: () =>
                                    setState(() => _activeDocType = 'terms'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () async {
                  ref.invalidate(legalDocumentProvider(_activeDocType));
                },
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
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: docAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(child: DealOneDotLoader()),
                          ),
                          error: (err, _) => DealOneErrorStateView(
                            error: err,
                            onRetry: () => ref.invalidate(
                              legalDocumentProvider(_activeDocType),
                            ),
                          ),
                          data: (doc) {
                            final body = isArabic
                                ? (doc.bodyAr ?? doc.bodyEn)
                                : (doc.bodyEn ?? doc.bodyAr);
                            final notice = isArabic
                                ? (doc.noticeAr ?? doc.noticeEn)
                                : (doc.noticeEn ?? doc.noticeAr);

                            final officialSections =
                                (doc.isOfficialContent &&
                                    body != null &&
                                    body.trim().isNotEmpty)
                                ? _parseOfficialSections(body, fallbackTitle)
                                : const <(String, String)>[];

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                LegalVersionMetaCard(doc: doc),
                                const SizedBox(height: AppSpacing.lg),

                                if (!doc.isOfficialContent ||
                                    officialSections.isEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.md,
                                    ),
                                    decoration: BoxDecoration(
                                      color: DealOneTokens.amber.withValues(
                                        alpha: 0.10,
                                      ),
                                      borderRadius: AppRadii.lg,
                                      border: Border.all(
                                        color: DealOneTokens.amber.withValues(
                                          alpha: 0.35,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.gavel_rounded,
                                          color: DealOneTokens.amber,
                                          size: 20,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Text(
                                            notice ??
                                                (isArabic
                                                    ? 'النص الرسمي لهذه الوثيقة قيد المراجعة والاعتماد القانوني عبر لوحة الإدارة.'
                                                    : 'Official legal copy for this document is pending legal approval and publication via the Admin Console.'),
                                            style: TextStyle(
                                              fontSize: 13,
                                              height: 1.5,
                                              color:
                                                  DealOneTokens.textPrimaryOf(
                                                    context,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  if (doc.draftSections.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: AppSpacing.sm,
                                      ),
                                      child: Text(
                                        isArabic
                                            ? 'هيكل المسودة (بانتظار الاعتماد الرسمي)'
                                            : 'Draft Outline (Awaiting Official Approval)',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: DealOneTokens.textSecondaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ),
                                    ...doc.draftSections.map(
                                      (section) => LegalContentSectionCard(
                                        heading: isArabic
                                            ? section.headingAr
                                            : section.headingEn,
                                        body: isArabic
                                            ? section.summaryAr
                                            : section.summaryEn,
                                        isDraft: true,
                                      ),
                                    ),
                                  ],
                                ] else ...[
                                  ...officialSections.map(
                                    (s) => LegalContentSectionCard(
                                      heading: s.$1,
                                      body: s.$2,
                                    ),
                                  ),
                                ],

                                const SizedBox(height: AppSpacing.md),

                                // Cross-link to the companion legal document
                                RelatedLegalDocumentLink(
                                  icon: isTerms
                                      ? Icons.privacy_tip_outlined
                                      : Icons.description_outlined,
                                  title: isTerms
                                      ? (isArabic
                                            ? 'سياسة الخصوصية'
                                            : 'Privacy Policy')
                                      : (isArabic
                                            ? 'الشروط والأحكام'
                                            : 'Terms & Conditions'),
                                  subtitle: isTerms
                                      ? (isArabic
                                            ? 'تعرّف على كيفية حماية بياناتك وخصوصيتك'
                                            : 'Learn how we collect, use, and protect your data')
                                      : (isArabic
                                            ? 'اطّلع على شروط استخدام منصة ديل ون'
                                            : 'Review the rules for using Deal One'),
                                  onTap: () => context.push(
                                    isTerms
                                        ? RouteNames.privacy
                                        : RouteNames.terms,
                                  ),
                                ),
                                if (!isTerms) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  RelatedLegalDocumentLink(
                                    icon: Icons.support_agent_rounded,
                                    title: isArabic
                                        ? 'التواصل بشأن الخصوصية والدعم'
                                        : 'Privacy & Support Contact',
                                    subtitle: isArabic
                                        ? 'افتح مركز المساعدة لأي استفسار يتعلق ببياناتك'
                                        : 'Visit Help Center for any data or privacy inquiries',
                                    onTap: () =>
                                        context.push(RouteNames.helpCenter),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalSegmentTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _LegalSegmentTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? DealOneTokens.navy : Colors.transparent,
      borderRadius: AppRadii.md,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.md,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? Colors.white
                    : DealOneTokens.textSecondaryOf(context),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? Colors.white
                        : DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
