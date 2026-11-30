import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/presentation/widgets/settings_section_card.dart';
import 'package:market_space/features/settings/presentation/widgets/settings_tile.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Help & Support Center: FAQs from backend CMS, quick actions to open
/// tickets/complaints/bug reports, and authenticated user's previous tickets.
class HelpCenterPage extends ConsumerWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isAuthenticated = ref.watch(sessionProvider).isAuthenticated;
    final hPad = context.horizontalScreenPadding;
    final faqAsync = ref.watch(supportFaqProvider);
    final ticketsAsync = isAuthenticated
        ? ref.watch(supportTicketsProvider)
        : const AsyncValue<List<SupportTicketEntity>>.data([]);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'مركز المساعدة والدعم' : 'Help & Support Center',
              showBackButton: true,
            ),
            Expanded(
              child: RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () async {
                  ref.invalidate(supportFaqProvider);
                  if (isAuthenticated) {
                    ref.invalidate(supportTicketsProvider);
                  }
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
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Quick Support Actions
                            SettingsSectionCard(
                              title: isArabic ? 'كيف نساعدك؟' : 'How can we help?',
                              children: [
                                SettingsTile(
                                  key: const Key('help_contact_support_tile'),
                                  icon: Icons.support_agent_rounded,
                                  title: isArabic
                                      ? 'تواصل مع الدعم الفني'
                                      : 'Contact Support',
                                  subtitle: isArabic
                                      ? 'استفسارات الحسابات والإعلانات'
                                      : 'Account and listing inquiries',
                                  onTap: () => _openTicket(
                                    context,
                                    isAuthenticated,
                                    'general',
                                  ),
                                ),
                                SettingsTile(
                                  key: const Key('help_submit_complaint_tile'),
                                  icon: Icons.report_problem_outlined,
                                  title: isArabic
                                      ? 'تقديم شكوى'
                                      : 'Submit a Complaint',
                                  subtitle: isArabic
                                      ? 'الإبلاغ عن تجربة غير مرضية أو مخالفة'
                                      : 'Report a dispute or marketplace violation',
                                  onTap: () => _openTicket(
                                    context,
                                    isAuthenticated,
                                    'complaint',
                                  ),
                                ),
                                SettingsTile(
                                  key: const Key('help_report_bug_tile'),
                                  icon: Icons.bug_report_outlined,
                                  title: isArabic
                                      ? 'الإبلاغ عن مشكلة تقنية'
                                      : 'Report a Technical Issue',
                                  subtitle: isArabic
                                      ? 'أعطال التطبيق أو أخطاء التحميل'
                                      : 'App bugs or connectivity errors',
                                  onTap: () => _openTicket(
                                    context,
                                    isAuthenticated,
                                    'technical',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // Previous Support Tickets
                            if (isAuthenticated) ...[
                              Text(
                                isArabic ? 'تذاكر الدعم السابقة' : 'My Support Tickets',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: DealOneTokens.textSecondaryOf(context),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              ticketsAsync.when(
                                loading: () => const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: Center(child: DealOneDotLoader()),
                                ),
                                error: (err, _) => DealOneErrorStateView(
                                  error: err,
                                  onRetry: () =>
                                      ref.invalidate(supportTicketsProvider),
                                ),
                                data: (tickets) {
                                  if (tickets.isEmpty) {
                                    return Container(
                                      padding: const EdgeInsets.all(
                                        AppSpacing.md,
                                      ),
                                      decoration:
                                          DealOneTokens.cardDecoration(context),
                                      child: Text(
                                        isArabic
                                            ? 'لا توجد تذاكر دعم سابقة حتى الآن.'
                                            : 'You have not submitted any support tickets yet.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: DealOneTokens.textSecondaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                  return Column(
                                    children: tickets
                                        .map(
                                          (t) => Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: AppSpacing.sm,
                                            ),
                                            child: _TicketCard(
                                              ticket: t,
                                              isArabic: isArabic,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                  );
                                },
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],

                            // FAQ Section
                            Text(
                              isArabic
                                  ? 'الأسئلة الشائعة'
                                  : 'Frequently Asked Questions',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            faqAsync.when(
                              loading: () => const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: Center(child: DealOneDotLoader()),
                              ),
                              error: (err, _) => DealOneErrorStateView(
                                error: err,
                                onRetry: () =>
                                    ref.invalidate(supportFaqProvider),
                              ),
                              data: (faqs) => Container(
                                decoration:
                                    DealOneTokens.cardDecoration(context),
                                clipBehavior: Clip.antiAlias,
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: Column(
                                    children: faqs
                                      .map(
                                        (item) => ExpansionTile(
                                          tilePadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.md,
                                            vertical: 2,
                                          ),
                                          childrenPadding:
                                              const EdgeInsets.fromLTRB(
                                            AppSpacing.md,
                                            0,
                                            AppSpacing.md,
                                            AppSpacing.md,
                                          ),
                                          title: Text(
                                            isArabic
                                                ? item.titleAr
                                                : item.titleEn,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  DealOneTokens.textPrimaryOf(
                                                context,
                                              ),
                                            ),
                                          ),
                                          children: [
                                            Align(
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              child: Text(
                                                isArabic
                                                    ? item.bodyAr
                                                    : item.bodyEn,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  height: 1.55,
                                                  color: DealOneTokens
                                                      .textSecondaryOf(context),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                      .toList(),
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
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openTicket(
    BuildContext context,
    bool isAuthenticated,
    String category,
  ) {
    if (!isAuthenticated) {
      context.push(RouteNames.login);
      return;
    }
    context.push('${RouteNames.supportTicket}?category=$category');
  }
}

class _TicketCard extends StatelessWidget {
  final SupportTicketEntity ticket;
  final bool isArabic;

  const _TicketCard({required this.ticket, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (ticket.status) {
      'RESOLVED' || 'CLOSED' => AppColors.successOf(context),
      'IN_PROGRESS' => AppColors.infoOf(context),
      _ => AppColors.warningOf(context),
    };
    final statusText = switch (ticket.status) {
      'RESOLVED' => isArabic ? 'تم الحل' : 'Resolved',
      'CLOSED' => isArabic ? 'مغلقة' : 'Closed',
      'IN_PROGRESS' => isArabic ? 'قيد المعالجة' : 'In Progress',
      _ => isArabic ? 'مفتوحة' : 'Open',
    };
    final dateStr =
        '${ticket.createdAt.year}-${ticket.createdAt.month.toString().padLeft(2, '0')}-${ticket.createdAt.day.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket.subject,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: AppRadii.full,
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            ticket.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${ticket.category.toUpperCase()} • $dateStr',
            style: TextStyle(
              fontSize: 11.5,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
