import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/presentation/providers/services_home_providers.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Dedicated full page for any Engineering Service Category / Sub-section
/// (e.g. صيانة وتكييف، تشطيبات وديكور هندسي، خدمات كهرباء، سباكة، نجارة، نقل عفش).
///
/// Backed by real `HomeServicesRepository.fetchServicesList` (`GET /listings`)
/// with live search, sorting, pull-to-refresh, and direct navigation to each service.
class EngineeringCategoryDetailPage extends ConsumerStatefulWidget {
  final String categorySlug;
  final String categoryNameAr;
  final String categoryNameEn;

  const EngineeringCategoryDetailPage({
    super.key,
    required this.categorySlug,
    required this.categoryNameAr,
    this.categoryNameEn = '',
  });

  @override
  ConsumerState<EngineeringCategoryDetailPage> createState() =>
      _EngineeringCategoryDetailPageState();
}

class _EngineeringCategoryDetailPageState
    extends ConsumerState<EngineeringCategoryDetailPage> {
  final _searchCtrl = TextEditingController();
  String _sortBy = 'popular';
  bool _loading = true;
  String? _error;
  List<ServiceItem> _items = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(homeServicesRepositoryProvider);
      final gov = ref.read(selectedGovernorateProvider);
      final city = ref.read(selectedCityProvider);

      final result = await repo.getServicesList(
        filters: ServicesFilterState(
          categorySlug: widget.categorySlug,
          searchQuery: _searchCtrl.text.trim(),
          sortBy: _sortBy,
        ),
        governorateId: gov?.id,
        cityId: city?.id,
        limit: 30,
      );

      if (mounted) {
        setState(() {
          _items = result.items;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final title = isArabic
        ? widget.categoryNameAr
        : (widget.categoryNameEn.isNotEmpty
            ? widget.categoryNameEn
            : widget.categoryNameAr);

    return Scaffold(
      key: Key('engineering_category_page_${widget.categorySlug}'),
      backgroundColor: ServicesDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      bottomNavigationBar: const DealOneSectionBottomNav(
        sectionId: 'services',
        activeTabId: SectionNavigationRegistry.homeTabId,
        allowInsideShell: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search & Sort Controls
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: TextField(
                key: const Key('eng_cat_search_field'),
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded),
                    onPressed: _load,
                  ),
                  hintText: isArabic
                      ? 'ابحث داخل $title...'
                      : 'Search in $title...',
                  filled: true,
                  fillColor: ServicesDarkTokens.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: ServicesDarkTokens.border,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                children: [
                  _sortChip(
                    'popular',
                    isArabic ? 'الأكثر طلباً' : 'Popular',
                  ),
                  const SizedBox(width: 8),
                  _sortChip(
                    'newest',
                    isArabic ? 'الأحدث' : 'Newest',
                  ),
                  const SizedBox(width: 8),
                  _sortChip(
                    'price_asc',
                    isArabic ? 'الأقل سعراً' : 'Price: Low',
                  ),
                  const SizedBox(width: 8),
                  _sortChip(
                    'price_desc',
                    isArabic ? 'الأعلى سعراً' : 'Price: High',
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isArabic
                                      ? 'تعذر تحميل خدمات $title'
                                      : 'Failed to load services',
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ElevatedButton(
                                  onPressed: _load,
                                  child: Text(
                                    isArabic ? 'إعادة المحاولة' : 'Retry',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _items.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.engineering_outlined,
                                      size: 48,
                                      color: ServicesDarkTokens.textSecondary,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      isArabic
                                          ? 'لا توجد خدمات منشورة في "$title" حالياً'
                                          : 'No published services in "$title" yet',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: ServicesDarkTokens.textPrimary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton.icon(
                                      onPressed: () => context.push(
                                        RouteNames.engineeringMyRequests,
                                      ),
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            ServicesDarkTokens.amber,
                                        foregroundColor: Colors.black,
                                      ),
                                      icon: const Icon(Icons.add_rounded),
                                      label: Text(
                                        isArabic
                                            ? 'اطلب خدمة مخصصة في هذا القسم'
                                            : 'Request Custom Service',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              color: ServicesDarkTokens.amber,
                              onRefresh: _load,
                              child: ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, idx) {
                                  final item = _items[idx];
                                  return InkWell(
                                    key: Key('eng_cat_item_${item.id}'),
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => context.push(
                                      RouteNames.listingDetailFor(item.id),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: ServicesDarkTokens.surface,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: ServicesDarkTokens.border,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: Container(
                                              width: 68,
                                              height: 68,
                                              color: ServicesDarkTokens
                                                  .surfaceElevated,
                                              child: item.imageUrl != null &&
                                                      item.imageUrl!.isNotEmpty
                                                  ? AppNetworkImage(
                                                      imageUrl: item.imageUrl!,
                                                      width: 68,
                                                      height: 68,
                                                      fit: BoxFit.cover,
                                                    )
                                                  : const Icon(
                                                      Icons.engineering_rounded,
                                                      color: ServicesDarkTokens
                                                          .amber,
                                                    ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: ServicesDarkTokens
                                                        .textPrimary,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  item.warrantyAndVisitTag,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: ServicesDarkTokens
                                                        .textSecondary,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Row(
                                                  children: [
                                                    Text(
                                                      '${item.price.toStringAsFixed(0)} ${item.currency}',
                                                      style: const TextStyle(
                                                        color:
                                                            ServicesDarkTokens
                                                                .amber,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                    const Spacer(),
                                                    Text(
                                                      '★ ${item.rating.toStringAsFixed(1)}',
                                                      style: const TextStyle(
                                                        color:
                                                            ServicesDarkTokens
                                                                .amber,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sortChip(String opt, String label) {
    final selected = _sortBy == opt;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: ServicesDarkTokens.amber,
      backgroundColor: ServicesDarkTokens.surface,
      labelStyle: TextStyle(
        color: selected ? Colors.black : ServicesDarkTokens.textPrimary,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        fontSize: 12,
      ),
      onSelected: (_) {
        setState(() => _sortBy = opt);
        _load();
      },
    );
  }
}
