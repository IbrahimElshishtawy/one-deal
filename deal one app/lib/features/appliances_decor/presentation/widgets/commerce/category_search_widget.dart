import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';

class CategorySearchWidget extends StatelessWidget {
  final TextEditingController controller;
  final bool isArabic;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onFilterTap;
  final bool hasActiveFilters;

  const CategorySearchWidget({
    super.key,
    required this.controller,
    required this.isArabic,
    required this.onChanged,
    required this.onClear,
    required this.onFilterTap,
    required this.hasActiveFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: CommerceDesignTokens.spaceLg,
        vertical: CommerceDesignTokens.spaceSm,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: isArabic
                    ? 'ابحث داخل القسم...'
                    : 'Search in this category...',
                hintStyle: CommerceDesignTokens.bodyMedium(context),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: CommerceDesignTokens.textSecondaryOf(context),
                ),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: onClear,
                      )
                    : null,
                filled: true,
                fillColor: CommerceDesignTokens.surfaceOf(context),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    CommerceDesignTokens.radiusMd,
                  ),
                  borderSide: BorderSide(
                    color: CommerceDesignTokens.borderOf(context),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    CommerceDesignTokens.radiusMd,
                  ),
                  borderSide: BorderSide(
                    color: CommerceDesignTokens.borderOf(context),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: CommerceDesignTokens.spaceSm),
          InkWell(
            onTap: onFilterTap,
            borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusMd),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: hasActiveFilters
                    ? CommerceDesignTokens.primary
                    : CommerceDesignTokens.surfaceOf(context),
                borderRadius: BorderRadius.circular(
                  CommerceDesignTokens.radiusMd,
                ),
                border: Border.all(
                  color: hasActiveFilters
                      ? CommerceDesignTokens.primary
                      : CommerceDesignTokens.borderOf(context),
                ),
              ),
              child: Icon(
                Icons.tune_rounded,
                color: hasActiveFilters
                    ? Colors.white
                    : CommerceDesignTokens.textPrimaryOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
