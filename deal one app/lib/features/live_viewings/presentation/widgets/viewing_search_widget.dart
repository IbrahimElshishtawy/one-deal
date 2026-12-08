import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';

class ViewingSearchWidget extends StatelessWidget {
  final TextEditingController controller;
  final bool isArabic;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onFilterTap;
  final bool hasActiveFilters;

  const ViewingSearchWidget({
    super.key,
    required this.controller,
    required this.isArabic,
    required this.onSubmitted,
    required this.onClear,
    required this.onFilterTap,
    required this.hasActiveFilters,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
              decoration: InputDecoration(
                hintText: isArabic
                    ? 'ابحث عن معاينة، عقار، أو منطقة...'
                    : 'Search viewings, properties, or areas...',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: onClear,
                      )
                    : null,
                filled: true,
                fillColor: DealOneTokens.inputFillOf(context),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: onFilterTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: hasActiveFilters
                    ? DealOneTokens.navy
                    : DealOneTokens.cardSurfaceOf(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasActiveFilters
                      ? DealOneTokens.navy
                      : DealOneTokens.cardBorderOf(context),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    color: hasActiveFilters
                        ? Colors.white
                        : DealOneTokens.textPrimaryOf(context),
                    size: 20,
                  ),
                  if (hasActiveFilters)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: DealOneTokens.amber,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
