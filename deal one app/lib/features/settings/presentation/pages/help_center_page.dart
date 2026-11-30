import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/presentation/widgets/support/faq_accordion_item.dart';
import 'package:market_space/features/settings/presentation/widgets/support/faq_category_chip_bar.dart';
import 'package:market_space/features/settings/presentation/widgets/support/help_search_field.dart';
import 'package:market_space/features/settings/presentation/widgets/support/support_action_card.dart';
import 'package:market_space/features/settings/presentation/widgets/support/support_request_list_item.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Complete Help Center hub: live search, FAQ categories, featured FAQs,
/// Contact Support, Submit a Complaint, Report a Technical Problem, and My Support Requests.
class HelpCenterPage extends ConsumerStatefulWidget {
  const HelpCenterPage({super.key});

  @override
  ConsumerState<HelpCenterPage> createState() => _HelpCenterPageState();
}

class _HelpCenterPageState extends ConsumerState<HelpCenterPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final isAuthenticated = ref.watch(sessionProvider).isAuthenticated;
    final faqAsync = ref.watch(supportFaqProvider);
    final ticketsAsync = isAuthenticated
        ? ref.watch(supportTicketsProvider)
        : const AsyncData<List<SupportTicketEntity>>([]);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'مركز المساعدة' : 'Help Center',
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
                            // Search bar
                            HelpSearchField(
                              controller: _searchController,
                              hintText: isArabic
                                  ? 'ابحث في الأسئلة الشائعة والمساعدة...'
                                  : 'Search FAQs and help topics...',
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v.trim()),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // FAQ Categories
                            FaqCategoryChipBar(
                              selectedCategory: _selectedCategory,
                              onSelected: (cat) =>
                                  setState(() => _selectedCategory = cat),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // FAQ section header
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    isArabic
                                        ? 'الأسئلة الشائعة'
                                        : 'Frequently Asked Questions',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: DealOneTokens.textPrimaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      context.push(RouteNames.supportFaq),
                                  child: Text(
                                    isArabic ? 'عرض الكل' : 'View All',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),

                            faqAsync.when(
                              loading: () => const Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: Center(child: DealOneDotLoader()),
                              ),
                              error: (err, _) => DealOneErrorStateView(
                                error: err,
                                onRetry: () =>
                                    ref.invalidate(supportFaqProvider),
                              ),
                              data: (items) {
                                final q = _searchQuery.toLowerCase();
                                final filtered = items.where((item) {
                                  final matchesCat =
                                      _selectedCategory == 'all' ||
                                      item.category.toLowerCase() ==
                                          _selectedCategory;
                                  if (!matchesCat) return false;
                                  if (q.isEmpty) return true;
                                  final text =
                                      '${item.titleAr} ${item.titleEn} ${item.bodyAr} ${item.bodyEn}'
                                          .toLowerCase();
                                  return text.contains(q);
                                }).toList();

                                if (filtered.isEmpty) {
                                  return DealOneEmptyStateView(
                                    icon: Icons.search_off_rounded,
                                    title: isArabic
                                        ? 'لا توجد نتائج مطابقة'
                                        : 'No matching FAQs',
                                    description: isArabic
                                        ? 'جرّب كلمات بحث أخرى أو تواصل مع فريق الدعم.'
                                        : 'Try a different keyword or contact our support team.',
                                  );
                                }

                                final visible = filtered.take(5).toList();
                                return Column(
                                  children: visible
                                      .map((item) => FaqAccordionItem(item: item))
                                      .toList(),
                                );
                              },
                            ),

                            const SizedBox(height: AppSpacing.lg),

                            // Quick Support Actions
                            Text(
                              isArabic ? 'تحتاج مزيداً من المساعدة؟' : 'Need More Help?',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),

                            SupportActionCard(
                              icon: Icons.report_problem_outlined,
                              iconColor: DealOneTokens.dangerRed,
                              title: isArabic
                                  ? 'تقديم شكوى'
                                  : 'Submit a Complaint',
                              subtitle: isArabic
                                  ? 'الإبلاغ عن إعلان مضلل، احتيال، أو نزاع في المنصة'
                                  : 'Report fraud, misleading listings, or marketplace disputes',
                              onTap: () =>
                                  context.push(RouteNames.submitComplaint),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            SupportActionCard(
                              icon: Icons.bug_report_outlined,
                              iconColor: DealOneTokens.amber,
                              title: isArabic
                                  ? 'الإبلاغ عن مشكلة تقنية'
                                  : 'Report a Technical Problem',
                              subtitle: isArabic
                                  ? 'أخطاء التطبيق، الأعطال، أو مشاكل الأداء مع إرفاق لقطة شاشة'
                                  : 'App crashes, bugs, or performance issues with screenshots',
                              onTap: () => context.push(
                                RouteNames.reportTechnicalProblem,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            SupportActionCard(
                              icon: Icons.support_agent_rounded,
                              title: isArabic
                                  ? 'تواصل مع الدعم الفني'
                                  : 'Contact Support',
                              subtitle: isArabic
                                  ? 'استفسار عام حول الحساب أو التوثيق أو الإعلانات'
                                  : 'General inquiries about your account, verification, or listings',
                              onTap: () => context.push(
                                '${RouteNames.supportTicket}?category=general',
                              ),
                            ),

                            if (isAuthenticated) ...[
                              const SizedBox(height: AppSpacing.sm),
                              SupportActionCard(
                                icon: Icons.confirmation_number_outlined,
                                iconColor: DealOneTokens.successGreen,
                                title: isArabic
                                    ? 'طلبات الدعم الخاصة بي'
                                    : 'My Support Requests',
                                subtitle: isArabic
                                    ? 'متابعة حالة الشكاوى والبلاغات التقنية والردود'
                                    : 'Track status updates and support responses',
                                onTap: () => context.push(
                                  RouteNames.mySupportRequests,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),

                              // Recent requests preview
                              ticketsAsync.when(
                                loading: () => const SizedBox.shrink(),
                                error: (_, _) => const SizedBox.shrink(),
                                data: (rawList) {
                                  if (rawList.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  final recent = rawList.take(3).toList();
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              isArabic
                                                  ? 'أحدث طلبات الدعم'
                                                  : 'Recent Support Requests',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    DealOneTokens.textPrimaryOf(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => context.push(
                                              RouteNames.mySupportRequests,
                                            ),
                                            child: Text(
                                              isArabic ? 'الكل' : 'See All',
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      ...recent.map(
                                        (ticket) => Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: AppSpacing.sm,
                                          ),
                                          child: SupportRequestListItem(
                                            ticket: ticket,
                                            onTap: () => context.push(
                                              RouteNames
                                                  .supportRequestDetailsFor(
                                                ticket.id,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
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
}
