import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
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
                                  ? 'ابحث في مركز المساعدة أو المشكلات...'
                                  : 'Search FAQs and help topics...',
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v.trim()),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // Instant Advisory Support Hero Card matching `Help and Support Center.png`
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: DealOneTokens.cardDecoration(context),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  width: 7,
                                                  height: 7,
                                                  decoration:
                                                      const BoxDecoration(
                                                        color:
                                                            DealOneTokens.navy,
                                                        shape: BoxShape.circle,
                                                      ),
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  isArabic
                                                      ? 'دعم استشاري فوري'
                                                      : 'Instant Support',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        DealOneTokens.textSecondaryOf(
                                                          context,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              isArabic
                                                  ? 'كيف يمكننا مساعدتك اليوم؟'
                                                  : 'How can we help you today?',
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w900,
                                                color:
                                                    DealOneTokens.textPrimaryOf(
                                                      context,
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              isArabic
                                                  ? 'فريق خدمة عملاء ديل ون متاح لمساعدتك طوال أيام الأسبوع من 9 ص وحتى 10 م'
                                                  : 'Deal One support team is available all week from 9 AM to 10 PM.',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                height: 1.45,
                                                color:
                                                    DealOneTokens.textSecondaryOf(
                                                      context,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: DealOneTokens.softTileBgOf(
                                            context,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.headset_mic_outlined,
                                          size: 22,
                                          color: DealOneTokens.textPrimaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            backgroundColor:
                                                DealOneTokens.softTileBgOf(
                                                  context,
                                                ),
                                            foregroundColor:
                                                DealOneTokens.textPrimaryOf(
                                                  context,
                                                ),
                                            side: BorderSide(
                                              color: DealOneTokens.cardBorderOf(
                                                context,
                                              ),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 11,
                                            ),
                                            shape: const RoundedRectangleBorder(
                                              borderRadius: AppRadii.md,
                                            ),
                                          ),
                                          onPressed: () => context.push(
                                            '${RouteNames.supportTicket}?category=general',
                                          ),
                                          icon: const Icon(
                                            Icons.chat_bubble_outline_rounded,
                                            size: 17,
                                          ),
                                          label: Text(
                                            isArabic
                                                ? 'تحدث مع الدعم'
                                                : 'Chat Support',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: DealOneTokens.navy,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 11,
                                            ),
                                            shape: const RoundedRectangleBorder(
                                              borderRadius: AppRadii.md,
                                            ),
                                          ),
                                          onPressed: () => context.push(
                                            RouteNames.submitComplaint,
                                          ),
                                          icon: const Icon(
                                            Icons.support_agent_rounded,
                                            size: 17,
                                          ),
                                          label: Text(
                                            isArabic
                                                ? 'تقديم طلب فوري'
                                                : 'Submit Request',
                                            style: const TextStyle(
                                              fontSize: 13,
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
                            const SizedBox(height: AppSpacing.sm),

                            // Working Hours Strip
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: DealOneTokens.softTileBgOf(context),
                                borderRadius: AppRadii.lg,
                                border: Border.all(
                                  color: DealOneTokens.cardBorderOf(context),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 18,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isArabic
                                              ? 'أوقات العمل المباشر'
                                              : 'Live Support Hours',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: DealOneTokens.textPrimaryOf(
                                              context,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          isArabic
                                              ? 'السبت - الخميس: 9:00 ص - 10:00 م'
                                              : 'Sat - Thu: 9:00 AM - 10:00 PM',
                                          style: TextStyle(
                                            fontSize: 11.5,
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
                                      vertical: 5,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: DealOneTokens.navy,
                                      borderRadius: AppRadii.full,
                                    ),
                                    child: Text(
                                      isArabic ? 'متاحون الآن' : 'Available',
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
                                      .map(
                                        (item) => FaqAccordionItem(item: item),
                                      )
                                      .toList(),
                                );
                              },
                            ),

                            const SizedBox(height: AppSpacing.lg),

                            // Quick Support Actions
                            Text(
                              isArabic
                                  ? 'تحتاج مزيداً من المساعدة؟'
                                  : 'Need More Help?',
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
                                onTap: () =>
                                    context.push(RouteNames.mySupportRequests),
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
                                              RouteNames.supportRequestDetailsFor(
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
