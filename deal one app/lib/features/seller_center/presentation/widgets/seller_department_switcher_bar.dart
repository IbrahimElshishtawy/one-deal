import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/accounts/presentation/providers/seller_category_permissions_provider.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';

/// Horizontal department switcher bar for multi-department sellers.
/// Displays ONLY departments where the seller holds an APPROVED permission
/// and updates `activeSellerDepartmentProvider` so all Seller Center tabs
/// reload isolated data for the selected department.
class SellerDepartmentSwitcherBar extends ConsumerWidget {
  const SellerDepartmentSwitcherBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permsAsync = ref.watch(sellerCategoryPermissionsProvider);
    final activeSlug = ref.watch(effectiveSellerDepartmentProvider);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return permsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (summary) {
        final approved = summary.permissions
            .where((p) => p.status == SellerCategoryPermissionStatus.approved)
            .toList();
        if (approved.length <= 1) return const SizedBox.shrink();

        return Container(
          height: 44,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: approved.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final item = approved[index];
              final isSelected = item.categorySlug == activeSlug;
              final label = isArabic
                  ? (item.labelAr.isNotEmpty ? item.labelAr : item.categorySlug)
                  : (item.labelEn.isNotEmpty ? item.labelEn : item.categorySlug);

              return ChoiceChip(
                label: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                selected: isSelected,
                selectedColor: DealOneTokens.navy,
                backgroundColor: Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected
                        ? DealOneTokens.navy
                        : DealOneTokens.cardBorderOf(context),
                  ),
                ),
                onSelected: (_) {
                  ref.read(activeSellerDepartmentProvider.notifier).state =
                      item.categorySlug;
                  ref.invalidate(sellerCommerceDashboardProvider);
                },
              );
            },
          ),
        );
      },
    );
  }
}
