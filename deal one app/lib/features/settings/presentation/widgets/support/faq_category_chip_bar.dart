import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';

class FaqCategoryOption {
  final String key;
  final String labelAr;
  final String labelEn;
  final IconData icon;

  const FaqCategoryOption({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    required this.icon,
  });
}

const List<FaqCategoryOption> kFaqCategories = [
  FaqCategoryOption(
    key: 'all',
    labelAr: 'الكل',
    labelEn: 'All',
    icon: Icons.apps_rounded,
  ),
  FaqCategoryOption(
    key: 'account',
    labelAr: 'الحساب',
    labelEn: 'Account',
    icon: Icons.person_outline_rounded,
  ),
  FaqCategoryOption(
    key: 'buying_selling',
    labelAr: 'البيع والشراء',
    labelEn: 'Buying & Selling',
    icon: Icons.shopping_bag_outlined,
  ),
  FaqCategoryOption(
    key: 'verification',
    labelAr: 'توثيق البائع',
    labelEn: 'Verification',
    icon: Icons.verified_outlined,
  ),
  FaqCategoryOption(
    key: 'listings',
    labelAr: 'إدارة الإعلانات',
    labelEn: 'Listings',
    icon: Icons.campaign_outlined,
  ),
  FaqCategoryOption(
    key: 'chat',
    labelAr: 'المحادثات',
    labelEn: 'Chat',
    icon: Icons.chat_bubble_outline_rounded,
  ),
  FaqCategoryOption(
    key: 'security',
    labelAr: 'الأمان',
    labelEn: 'Security',
    icon: Icons.security_rounded,
  ),
];

/// Horizontal scrollable category filter chips for Help Center and FAQ.
class FaqCategoryChipBar extends StatelessWidget {
  final String selectedCategory;
  final ValueChanged<String> onSelected;

  const FaqCategoryChipBar({
    super.key,
    required this.selectedCategory,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kFaqCategories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = kFaqCategories[index];
          final selected = selectedCategory == cat.key;
          return ChoiceChip(
            selected: selected,
            showCheckmark: false,
            avatar: Icon(
              cat.icon,
              size: 16,
              color: selected
                  ? Colors.white
                  : DealOneTokens.textSecondaryOf(context),
            ),
            label: Text(
              isArabic ? cat.labelAr : cat.labelEn,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white
                    : DealOneTokens.textPrimaryOf(context),
              ),
            ),
            selectedColor: DealOneTokens.navy,
            backgroundColor: DealOneTokens.cardSurfaceOf(context),
            side: BorderSide(
              color: selected
                  ? DealOneTokens.navy
                  : DealOneTokens.cardBorderOf(context),
            ),
            shape: const RoundedRectangleBorder(borderRadius: AppRadii.full),
            onSelected: (_) => onSelected(cat.key),
          );
        },
      ),
    );
  }
}
