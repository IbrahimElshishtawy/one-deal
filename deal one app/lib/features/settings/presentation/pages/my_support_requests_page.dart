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
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/presentation/widgets/support/support_request_list_item.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// My Support Requests page: displays the authenticated user's complaints,
/// technical reports, and general support tickets with status & type filtering,
/// pagination, pull-to-refresh, and detail navigation.
class MySupportRequestsPage extends ConsumerStatefulWidget {
  const MySupportRequestsPage({super.key});

  @override
  ConsumerState<MySupportRequestsPage> createState() =>
      _MySupportRequestsPageState();
}

class _MySupportRequestsPageState extends ConsumerState<MySupportRequestsPage> {
  String _selectedType = 'all';
  String _selectedStatus = 'all';

  List<SupportTicketEntity> _items = const [];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _fetchPage(reset: true);
  }

  Future<void> _fetchPage({required bool reset}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    } else {
      if (_loadingMore || !_hasMore) return;
      setState(() => _loadingMore = true);
    }

    try {
      final targetPage = reset ? 1 : _page + 1;
      final res = await ref
          .read(userSettingsRepositoryProvider)
          .getSupportTicketsPage(
            category: _selectedType == 'all' ? null : _selectedType,
            status: _selectedStatus == 'all' ? null : _selectedStatus,
            page: targetPage,
            limit: 15,
          );
      if (!mounted) return;
      setState(() {
        _items = reset ? res.items : [..._items, ...res.items];
        _page = res.page;
        _hasMore = res.hasMore;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;

    final typeOptions = <(String, String)>[
      ('all', isArabic ? 'الكل' : 'All Types'),
      ('complaint', isArabic ? 'شكاوى' : 'Complaints'),
      ('technical', isArabic ? 'مشاكل تقنية' : 'Technical'),
      ('general', isArabic ? 'دعم عام' : 'General'),
    ];

    final statusOptions = <(String, String)>[
      ('all', isArabic ? 'كل الحالات' : 'All Statuses'),
      ('OPEN', isArabic ? 'مفتوح' : 'Open'),
      ('IN_PROGRESS', isArabic ? 'قيد المعالجة' : 'In Progress'),
      ('RESOLVED', isArabic ? 'تم الحل' : 'Resolved'),
      ('CLOSED', isArabic ? 'مغلق' : 'Closed'),
    ];

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'طلبات الدعم الخاصة بي' : 'My Support Requests',
              showBackButton: true,
            ),
            Expanded(
              child: RefreshIndicator(
                color: DealOneTokens.navy,
                onRefresh: () => _fetchPage(reset: true),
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
                            // Type filters
                            SizedBox(
                              height: 38,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: typeOptions.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final opt = typeOptions[index];
                                  final selected = _selectedType == opt.$1;
                                  return ChoiceChip(
                                    selected: selected,
                                    showCheckmark: false,
                                    label: Text(
                                      opt.$2,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? Colors.white
                                            : DealOneTokens.textPrimaryOf(
                                                context,
                                              ),
                                      ),
                                    ),
                                    selectedColor: DealOneTokens.navy,
                                    backgroundColor:
                                        DealOneTokens.cardSurfaceOf(context),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: AppRadii.full,
                                    ),
                                    onSelected: (_) {
                                      if (_selectedType == opt.$1) return;
                                      setState(() => _selectedType = opt.$1);
                                      _fetchPage(reset: true);
                                    },
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),

                            // Status filters
                            SizedBox(
                              height: 36,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: statusOptions.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final opt = statusOptions[index];
                                  final selected = _selectedStatus == opt.$1;
                                  return FilterChip(
                                    selected: selected,
                                    showCheckmark: false,
                                    label: Text(
                                      opt.$2,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? DealOneTokens.navy
                                            : DealOneTokens.textSecondaryOf(
                                                context,
                                              ),
                                      ),
                                    ),
                                    selectedColor: DealOneTokens.navy
                                        .withValues(alpha: 0.14),
                                    backgroundColor:
                                        DealOneTokens.cardSurfaceOf(context),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: AppRadii.full,
                                    ),
                                    onSelected: (_) {
                                      if (_selectedStatus == opt.$1) return;
                                      setState(() => _selectedStatus = opt.$1);
                                      _fetchPage(reset: true);
                                    },
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            if (_loading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 48),
                                child: Center(child: DealOneDotLoader()),
                              )
                            else if (_error != null && _items.isEmpty)
                              DealOneErrorStateView(
                                error: _error!,
                                onRetry: () => _fetchPage(reset: true),
                              )
                            else if (_items.isEmpty)
                              DealOneEmptyStateView(
                                icon: Icons.confirmation_number_outlined,
                                title: isArabic
                                    ? 'لا توجد طلبات دعم'
                                    : 'No Support Requests',
                                description: isArabic
                                    ? 'يمكنك تقديم شكوى أو الإبلاغ عن مشكلة تقنية من مركز المساعدة.'
                                    : 'You can submit a complaint or technical report from the Help Center.',
                              )
                            else ...[
                              ..._items.map(
                                (ticket) => Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.sm,
                                  ),
                                  child: SupportRequestListItem(
                                    ticket: ticket,
                                    onTap: () async {
                                      await context.push(
                                        RouteNames.supportRequestDetailsFor(
                                          ticket.id,
                                        ),
                                      );
                                      if (mounted) _fetchPage(reset: true);
                                    },
                                  ),
                                ),
                              ),
                              if (_hasMore)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: AppSpacing.sm,
                                  ),
                                  child: OutlinedButton(
                                    onPressed: _loadingMore
                                        ? null
                                        : () => _fetchPage(reset: false),
                                    child: _loadingMore
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(
                                            isArabic
                                                ? 'تحميل المزيد'
                                                : 'Load More',
                                          ),
                                  ),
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
