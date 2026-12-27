import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';

/// Compact Dark Mode Calendar Date Strip showing Amber dots on dates with
/// scheduled viewings.
class ViewingsCalendarStrip extends StatelessWidget {
  final List<PropertyViewing> viewings;
  final DateTime? selectedDate;
  final ValueChanged<DateTime?> onDateSelected;

  const ViewingsCalendarStrip({
    super.key,
    required this.viewings,
    required this.selectedDate,
    required this.onDateSelected,
  });

  static const Color _amber = Color(0xFFF59E0B);
  static const List<String> _dayNames = [
    'إثنين',
    'ثلاثاء',
    'أربعاء',
    'خميس',
    'جمعة',
    'سبت',
    'أحد',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(14, (i) => today.add(Duration(days: i)));

    bool hasViewingOn(DateTime d) => viewings.any(
      (v) =>
          v.scheduledAt.year == d.year &&
          v.scheduledAt.month == d.month &&
          v.scheduledAt.day == d.day,
    );

    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final day = days[index];
          final isSelected =
              selectedDate != null &&
              selectedDate!.year == day.year &&
              selectedDate!.month == day.month &&
              selectedDate!.day == day.day;
          final hasDot = hasViewingOn(day);

          return GestureDetector(
            onTap: () => onDateSelected(isSelected ? null : day),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 56,
              decoration: BoxDecoration(
                color: isSelected ? _amber : const Color(0xFF1A1D21),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? _amber : const Color(0xFF2A2F36),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _dayNames[(day.weekday - 1).clamp(0, 6)],
                    style: TextStyle(
                      color: isSelected
                          ? const Color(0xFF111827)
                          : const Color(0xFF94A3B8),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      color: isSelected
                          ? const Color(0xFF111827)
                          : Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: hasDot
                          ? (isSelected ? const Color(0xFF111827) : _amber)
                          : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
