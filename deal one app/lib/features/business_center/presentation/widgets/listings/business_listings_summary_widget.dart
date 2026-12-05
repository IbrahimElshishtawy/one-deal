import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/business_center/presentation/providers/business_listings_provider.dart';
import 'package:market_space/features/business_center/presentation/widgets/common/business_center_state_widgets.dart';

class BusinessListingsSummaryWidget extends ConsumerWidget {
  const BusinessListingsSummaryWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final listingsAsync = ref.watch(businessListingsProvider);

    return BusinessCenterSectionShell(
      key: const Key('business_listings_summary_widget'),
      title: isArabic ? 'إعلاناتي ومنتجاتي' : 'My Listings & Products',
      icon: Icons.inventory_2_outlined,
      trailing: TextButton(
        onPressed: () => context.push(RouteNames.sellerCenter),
        child: Text(isArabic ? 'إدارة الكل' : 'Manage All'),
      ),
      child: listingsAsync.when(
        loading: () => const BusinessCenterLoadingWidget(),
        error: (_, _) => BusinessCenterErrorWidget(
          message: isArabic
              ? 'فشل تحميل ملخص الإعلانات'
              : 'Failed to load listings summary',
          onRetry: () => ref.invalidate(businessListingsProvider),
        ),
        data: (data) {
          if (data.total == 0) {
            return BusinessCenterEmptyWidget(
              icon: Icons.list_alt_outlined,
              title: isArabic ? 'لا توجد إعلانات بعد' : 'No listings yet',
              subtitle: isArabic
                  ? 'ستظهر إعلاناتك ومنتجاتك المعتمدة هنا.'
                  : 'Your listings and products will appear here.',
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CountChip(isArabic ? 'الكل' : 'Total', data.total),
                  _CountChip(isArabic ? 'نشط' : 'Active', data.active),
                  _CountChip(isArabic ? 'مراجعة' : 'Pending', data.pending),
                  _CountChip(isArabic ? 'مرفوض' : 'Rejected', data.rejected),
                  _CountChip(isArabic ? 'مسودة' : 'Draft', data.draft),
                  if (data.expired > 0)
                    _CountChip(isArabic ? 'منتهي' : 'Expired', data.expired),
                ],
              ),
              if (data.items.isNotEmpty) ...[
                const SizedBox(height: 10),
                ...data.items
                    .take(3)
                    .map(
                      (item) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: DealOneTokens.textPrimaryOf(context),
                          ),
                        ),
                        subtitle: Text(
                          '${item.price.toStringAsFixed(0)} ${item.currency} • ${item.viewsCount} ${isArabic ? 'مشاهدة' : 'views'}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: DealOneTokens.textSecondaryOf(context),
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                        ),
                        onTap: () => context.push('/listings/${item.id}'),
                      ),
                    ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final String label;
  final int count;

  const _CountChip(this.label, this.count);

  @override
  Widget build(BuildContext context) {
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text('$label: $count', style: const TextStyle(fontSize: 11.5)),
    );
  }
}
