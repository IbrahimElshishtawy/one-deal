import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/real_estate/offers/domain/models/real_estate_offer_models.dart';
import 'package:market_space/features/real_estate/offers/presentation/pages/real_estate_offer_detail_page.dart';
import 'package:market_space/features/real_estate/offers/presentation/providers/real_estate_offers_provider.dart';

class RealEstateOffersHubPage extends ConsumerStatefulWidget {
  final bool initialSellerTab;
  const RealEstateOffersHubPage({super.key, this.initialSellerTab = false});

  @override
  ConsumerState<RealEstateOffersHubPage> createState() =>
      _RealEstateOffersHubPageState();
}

class _RealEstateOffersHubPageState
    extends ConsumerState<RealEstateOffersHubPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _offerTypeFilter; // null = all, PURCHASE, RENTAL

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialSellerTab ? 1 : 0,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E1116),
        appBar: AppBar(
          backgroundColor: const Color(0xFF151922),
          title: const Text(
            'عروض العقارات',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: const Color(0xFFF5A623),
            labelColor: const Color(0xFFF5A623),
            unselectedLabelColor: Colors.white60,
            tabs: const [
              Tab(text: 'عروضي المقدمة'),
              Tab(text: 'العروض الواردة (بائع/وسيط)'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'الكل',
                    selected: _offerTypeFilter == null,
                    onTap: () => setState(() => _offerTypeFilter = null),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'عروض شراء',
                    selected: _offerTypeFilter == 'PURCHASE',
                    onTap: () => setState(() => _offerTypeFilter = 'PURCHASE'),
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'عروض إيجار',
                    selected: _offerTypeFilter == 'RENTAL',
                    onTap: () => setState(() => _offerTypeFilter = 'RENTAL'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _OffersList(
                    provider: myRealEstateOffersProvider(_offerTypeFilter),
                    emptyMessage: 'لم تقدم أي عروض عقارية بعد',
                  ),
                  _OffersList(
                    provider: incomingRealEstateOffersProvider(_offerTypeFilter),
                    emptyMessage: 'لا توجد عروض واردة على عقاراتك حالياً',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: const Color(0xFFF5A623),
      backgroundColor: const Color(0xFF151922),
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white70,
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _OffersList extends ConsumerWidget {
  final AutoDisposeFutureProvider<List<RealEstateOfferWorkflow>> provider;
  final String emptyMessage;
  const _OffersList({required this.provider, required this.emptyMessage});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncOffers = ref.watch(provider);
    return asyncOffers.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'حدث خطأ أثناء تحميل العروض',
              style: TextStyle(color: Colors.redAccent),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => ref.invalidate(provider),
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Text(
              emptyMessage,
              style: const TextStyle(color: Colors.white60),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(provider),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final wf = items[index];
              final amountLabel = wf.isPurchase && wf.purchaseOffers.isNotEmpty
                  ? '${wf.purchaseOffers.first.proposedPrice.toStringAsFixed(0)} ${wf.purchaseOffers.first.currency}'
                  : wf.isRental && wf.rentalOffers.isNotEmpty
                      ? '${wf.rentalOffers.first.proposedRent.toStringAsFixed(0)} ${wf.rentalOffers.first.currency}'
                      : '-';
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          RealEstateOfferDetailPage(workflowId: wf.id),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF151922),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Chip(
                            label: Text(
                              wf.isPurchase ? 'عرض شراء' : 'عرض إيجار',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            backgroundColor: wf.isPurchase
                                ? const Color(0xFFF5A623).withValues(alpha: 0.2)
                                : Colors.teal.withValues(alpha: 0.2),
                          ),
                          Text(
                            wf.currentStatus,
                            style: const TextStyle(
                              color: Color(0xFFF5A623),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        wf.listingTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'المرجع: ${wf.reference} • القيمة: $amountLabel',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
