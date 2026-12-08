import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';

class ViewingCategoryTabsWidget extends StatelessWidget {
  final ViewingTimeframeTab selectedTab;
  final bool isArabic;
  final ValueChanged<ViewingTimeframeTab> onSelectTab;

  const ViewingCategoryTabsWidget({
    super.key,
    required this.selectedTab,
    required this.isArabic,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    const tabs = [
      ViewingTimeframeTab.upcoming,
      ViewingTimeframeTab.today,
      ViewingTimeframeTab.all,
      ViewingTimeframeTab.completed,
      ViewingTimeframeTab.cancelled,
    ];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final tab = tabs[index];
          final isSelected = tab == selectedTab;
          return ChoiceChip(
            label: Text(tab.label(isArabic: isArabic)),
            selected: isSelected,
            onSelected: (_) => onSelectTab(tab),
            selectedColor: DealOneTokens.navy,
            backgroundColor: DealOneTokens.cardSurfaceOf(context),
            side: BorderSide(
              color: isSelected
                  ? DealOneTokens.navy
                  : DealOneTokens.cardBorderOf(context),
            ),
            labelStyle: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isSelected
                  ? Colors.white
                  : DealOneTokens.textPrimaryOf(context),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          );
        },
      ),
    );
  }
}
