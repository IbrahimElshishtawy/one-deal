import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';

/// Debounced search input widget supporting title, listing ID, category, and location search.
class ListingSearchWidget extends StatelessWidget {
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const ListingSearchWidget({
    super.key,
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: isArabic
            ? 'ابحث بالعنوان، الرقم، القسم، أو المدينة...'
            : 'Search title, ID, category, or city...',
        hintStyle: TextStyle(
          fontSize: 13,
          color: DealOneTokens.textSecondaryOf(context),
        ),
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: query.isNotEmpty
            ? IconButton(
                tooltip: isArabic ? 'مسح البحث' : 'Clear search',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: onClear,
              )
            : null,
        isDense: true,
        filled: true,
        fillColor: DealOneTokens.cardSurfaceOf(context),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: DealOneTokens.cardBorderOf(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: DealOneTokens.cardBorderOf(context)),
        ),
      ),
    );
  }
}
