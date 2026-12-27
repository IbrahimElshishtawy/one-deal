import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// Module 3: Horizontal Scrollable Quick-Filter Pills Rail.
/// (`الكل`, `خصومات اليوم 🔥`, `وصل حديثاً`, `شحن مجاني`, `ماركات أصلية`).
class FashionQuickFilterRail extends StatelessWidget {
  final List<FashionQuickFilter> filters;
  final FashionQuickFilterId activeFilter;
  final ValueChanged<FashionQuickFilterId> onSelected;

  const FashionQuickFilterRail({
    super.key,
    required this.filters,
    required this.activeFilter,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (filters.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: filters.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final item = filters[index];
            final isActive = item.id == activeFilter;
            return Material(
              color: isActive
                  ? FashionDarkTokens.amber
                  : FashionDarkTokens.surface,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: () => onSelected(item.id),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isActive
                          ? FashionDarkTokens.amber
                          : FashionDarkTokens.border,
                    ),
                  ),
                  child: Text(
                    item.labelAr,
                    style: TextStyle(
                      color: isActive
                          ? const Color(0xFF111317)
                          : FashionDarkTokens.textSecondary,
                      fontSize: 12.5,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
