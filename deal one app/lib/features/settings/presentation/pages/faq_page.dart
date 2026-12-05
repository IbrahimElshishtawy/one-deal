import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/features/settings/presentation/widgets/support/faq_accordion_item.dart';
import 'package:market_space/features/settings/presentation/widgets/support/faq_category_chip_bar.dart';
import 'package:market_space/features/settings/presentation/widgets/support/help_search_field.dart';
import 'package:market_space/features/settings/presentation/widgets/support/support_action_card.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Dedicated Frequently Asked Questions (FAQ) page with search,
/// category filter chips, expandable answers, empty state, and support CTA.
class FaqPage extends ConsumerStatefulWidget {
  final String? initialCategory;

  const FaqPage({super.key, this.initialCategory});

  @override
  ConsumerState<FaqPage> createState() => _FaqPageState();
}

class _FaqPageState extends ConsumerState<FaqPage> {
  final _searchController = TextEditingController();
  late String _selectedCategory;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory ?? 'all';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final faqAsync = ref.watch(supportFaqProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic
                  ? 'الأسئلة الشائعة'
                  : 'Frequently Asked Questions',
              showBackButton: true,
            ),
            Expanded(
              child: RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () async {
                  ref.invalidate(supportFaqProvider);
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
                            HelpSearchField(
                              controller: _searchController,
                              hintText: isArabic
                                  ? 'ابحث عن سؤال...'
                                  : 'Search questions...',
                              onChanged: (v) =>
                                  setState(() => _query = v.trim()),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            FaqCategoryChipBar(
                              selectedCategory: _selectedCategory,
                              onSelected: (cat) =>
                                  setState(() => _selectedCategory = cat),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            faqAsync.when(
                              loading: () => const Padding(
                                padding: EdgeInsets.symmetric(vertical: 48),
                                child: Center(child: DealOneDotLoader()),
                              ),
                              error: (err, _) => DealOneErrorStateView(
                                error: err,
                                onRetry: () =>
                                    ref.invalidate(supportFaqProvider),
                              ),
                              data: (items) {
                                final q = _query.toLowerCase();
                                final filtered = items.where((item) {
                                  final matchesCat =
                                      _selectedCategory == 'all' ||
                                      item.category.toLowerCase() ==
                                          _selectedCategory;
                                  if (!matchesCat) return false;
                                  if (q.isEmpty) return true;
                                  final haystack =
                                      '${item.titleAr} ${item.titleEn} ${item.bodyAr} ${item.bodyEn}'
                                          .toLowerCase();
                                  return haystack.contains(q);
                                }).toList();

                                if (filtered.isEmpty) {
                                  return Column(
                                    children: [
                                      DealOneEmptyStateView(
                                        icon: Icons.quiz_outlined,
                                        title: isArabic
                                            ? 'لا توجد أسئلة مطابقة'
                                            : 'No matching questions',
                                        description: isArabic
                                            ? 'لم نجد إجابة مطابقة لبحثك. يمكنك التواصل مباشرة مع فريق الدعم.'
                                            : 'We could not find a matching answer. Feel free to contact our support team.',
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      SupportActionCard(
                                        icon: Icons.support_agent_rounded,
                                        title: isArabic
                                            ? 'تواصل مع الدعم'
                                            : 'Contact Support',
                                        subtitle: isArabic
                                            ? 'افتح تذكرة دعم وسنرد عليك في أقرب وقت'
                                            : 'Open a support ticket and we will help you',
                                        onTap: () => context.push(
                                          '${RouteNames.supportTicket}?category=general',
                                        ),
                                      ),
                                    ],
                                  );
                                }

                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    ...filtered.map(
                                      (item) => FaqAccordionItem(item: item),
                                    ),
                                    const SizedBox(height: AppSpacing.lg),
                                    SupportActionCard(
                                      icon: Icons.support_agent_rounded,
                                      title: isArabic
                                          ? 'لم تجد إجابتك؟ تواصل معنا'
                                          : 'Still need help? Contact Support',
                                      subtitle: isArabic
                                          ? 'فريق دعم ديل ون جاهز لمساعدتك'
                                          : 'The Deal One support team is ready to assist you',
                                      onTap: () => context.push(
                                        '${RouteNames.supportTicket}?category=general',
                                      ),
                                    ),
                                  ],
                                );
                              },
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
}
