import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';

/// Module 2: Horizontal Scrollable Request Status Filter Pills with Live Counts.
class RequestStatusFilterPills extends StatelessWidget {
  final PropertyRequestFilterTab activeTab;
  final PropertyRequestCounts counts;
  final ValueChanged<PropertyRequestFilterTab> onTabSelected;

  const RequestStatusFilterPills({
    super.key,
    required this.activeTab,
    required this.counts,
    required this.onTabSelected,
  });

  static const Color _amber = Color(0xFFF59E0B);
  static const Color _surface = Color(0xFF1A1D21);
  static const Color _border = Color(0xFF2A2F36);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: PropertyRequestFilterTab.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final tab = PropertyRequestFilterTab.values[index];
          final isSelected = tab == activeTab;
          final count = counts.countFor(tab);
          final showCount = tab != PropertyRequestFilterTab.completed && count > 0;
          final label = showCount ? '${tab.labelAr} ($count)' : tab.labelAr;
          final isOffersInactive =
              !isSelected && tab == PropertyRequestFilterTab.offersReceived;

          return GestureDetector(
            onTap: () => onTabSelected(tab),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected
                    ? _amber
                    : (isOffersInactive
                          ? _amber.withValues(alpha: 0.1)
                          : _surface),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected
                      ? _amber
                      : (isOffersInactive
                            ? _amber.withValues(alpha: 0.45)
                            : _border),
                  width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? const Color(0xFF111827)
                      : (isOffersInactive
                            ? const Color(0xFFFCD34D)
                            : Colors.white),
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
