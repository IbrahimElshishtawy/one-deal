import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Custom blurred-backdrop inspection date picker modal matching
/// `Dimmed Underlay Context (طلب معاينة Screen - Blurred Background).png`.
class InspectionCalendarModal extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  const InspectionCalendarModal({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialDate,
    DateTime? firstDate,
    DateTime? lastDate,
  }) {
    final now = DateTime.now();
    final minDate = firstDate ?? DateTime(now.year, now.month, now.day);
    final maxDate = lastDate ?? minDate.add(const Duration(days: 90));

    final textDirection = Directionality.of(context);
    return showGeneralDialog<DateTime>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: const Color(0xFF0F172A).withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) => Directionality(
        textDirection: textDirection,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
          child: Center(
            child: InspectionCalendarModal(
              initialDate: initialDate,
              firstDate: minDate,
              lastDate: maxDate,
            ),
          ),
        ),
      ),
      transitionBuilder: (_, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<InspectionCalendarModal> createState() =>
      _InspectionCalendarModalState();
}

class _InspectionCalendarModalState extends State<InspectionCalendarModal> {
  late DateTime _displayedMonth;
  late DateTime _selectedDate;

  static const List<String> _arMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _enMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  // Week starts Saturday to match Egyptian / Arabic calendar design
  static const List<String> _arWeekdays = [
    'سبت',
    'أحد',
    'إثنين',
    'ثلاثاء',
    'أربعاء',
    'خميس',
    'جمعة',
  ];

  static const List<String> _enWeekdays = [
    'Sat',
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
  ];

  static const List<String> _arFullWeekdays = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _enFullWeekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isSelectable(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final min = DateTime(
      widget.firstDate.year,
      widget.firstDate.month,
      widget.firstDate.day,
    );
    final max = DateTime(
      widget.lastDate.year,
      widget.lastDate.month,
      widget.lastDate.day,
    );
    if (normalized.isBefore(min) || normalized.isAfter(max)) return false;
    return true;
  }

  bool get _canGoPrevMonth {
    final prev = DateTime(_displayedMonth.year, _displayedMonth.month - 1);
    final minMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    return !prev.isBefore(minMonth);
  }

  bool get _canGoNextMonth {
    final next = DateTime(_displayedMonth.year, _displayedMonth.month + 1);
    final maxMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    return !next.isAfter(maxMonth);
  }

  List<DateTime> _buildCalendarCells() {
    final firstOfMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month,
      1,
    );
    // DateTime.weekday: Mon=1..Sat=6, Sun=7. Map Sat->0, Sun->1, Mon->2..Fri->6
    final leadingOffset = (firstOfMonth.weekday + 1) % 7;
    final start = firstOfMonth.subtract(Duration(days: leadingOffset));
    return List<DateTime>.generate(
      42,
      (i) => DateTime(start.year, start.month, start.day + i),
    );
  }

  String _formatSelectedDate(DateTime d, bool isArabic) {
    final wd = isArabic
        ? _arFullWeekdays[d.weekday - 1]
        : _enFullWeekdays[d.weekday - 1];
    final month = isArabic ? _arMonths[d.month - 1] : _enMonths[d.month - 1];
    return isArabic
        ? '$wd، ${d.day} $month ${d.year}'
        : '$wd, ${d.day} $month ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final cells = _buildCalendarCells();
    final monthTitle = isArabic
        ? '${_arMonths[_displayedMonth.month - 1]} ${_displayedMonth.year}'
        : '${_enMonths[_displayedMonth.month - 1]} ${_displayedMonth.year}';
    final weekdays = isArabic ? _arWeekdays : _enWeekdays;

    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 380,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: DealOneTokens.cardBorderOf(context)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top handle indicator
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: DealOneTokens.navy.withValues(alpha: 0.22),
                      borderRadius: AppRadii.full,
                    ),
                  ),
                ),

                // Month & Year Header + Prev/Next controls
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: DealOneTokens.softTileBgOf(context),
                        borderRadius: AppRadii.md,
                      ),
                      child: Icon(
                        Icons.calendar_month_rounded,
                        size: 20,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            monthTitle,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                          ),
                          Text(
                            isArabic
                                ? 'اختر اليوم المناسب للمعاينة'
                                : 'Choose a viewing date',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _MonthNavButton(
                      icon: Icons.chevron_left_rounded,
                      enabled: _canGoPrevMonth,
                      onTap: () {
                        if (_canGoPrevMonth) {
                          setState(() {
                            _displayedMonth = DateTime(
                              _displayedMonth.year,
                              _displayedMonth.month - 1,
                            );
                          });
                        }
                      },
                    ),
                    const SizedBox(width: 6),
                    _MonthNavButton(
                      icon: Icons.chevron_right_rounded,
                      enabled: _canGoNextMonth,
                      onTap: () {
                        if (_canGoNextMonth) {
                          setState(() {
                            _displayedMonth = DateTime(
                              _displayedMonth.year,
                              _displayedMonth.month + 1,
                            );
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Weekday strip
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: DealOneTokens.softTileBgOf(context),
                    borderRadius: AppRadii.full,
                  ),
                  child: Row(
                    children: weekdays
                        .map(
                          (day) => Expanded(
                            child: Text(
                              day,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // 6x7 Calendar Grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cells.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 4,
                    childAspectRatio: 0.95,
                  ),
                  itemBuilder: (context, index) {
                    final date = cells[index];
                    final isInMonth = date.month == _displayedMonth.month;
                    final selectable = isInMonth && _isSelectable(date);
                    final isSelected = _isSameDay(date, _selectedDate);

                    return InkWell(
                      onTap: selectable
                          ? () => setState(() => _selectedDate = date)
                          : null,
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? DealOneTokens.navy
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${date.day}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSelected || selectable
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : selectable
                                    ? DealOneTokens.textPrimaryOf(context)
                                    : DealOneTokens.textSecondaryOf(context)
                                          .withValues(alpha: 0.38),
                              ),
                            ),
                            const SizedBox(height: 3),
                            if (selectable || isSelected)
                              Container(
                                width: 5,
                                height: 5,
                                decoration: const BoxDecoration(
                                  color: DealOneTokens.amberWarm,
                                  shape: BoxShape.circle,
                                ),
                              )
                            else
                              const SizedBox(height: 5),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                // Selected date summary bar
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: DealOneTokens.softTileBgOf(context),
                    borderRadius: AppRadii.md,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_available_rounded,
                        size: 18,
                        color: DealOneTokens.amber,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isArabic ? 'الموعد المحدد:' : 'Selected Date:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _formatSelectedDate(_selectedDate, isArabic),
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: DealOneTokens.textPrimaryOf(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Legend Row
                Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _LegendItem(
                      color: DealOneTokens.amberWarm,
                      label: isArabic ? 'متاح للمعاينة' : 'Available',
                    ),
                    _LegendItem(
                      color: DealOneTokens.navy,
                      label: isArabic ? 'اليوم المختار' : 'Selected',
                    ),
                    _LegendItem(
                      color: DealOneTokens.textSecondaryOf(context)
                          .withValues(alpha: 0.45),
                      label: isArabic ? 'غير متاح' : 'Unavailable',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        key: const Key('inspection_calendar_confirm_btn'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DealOneTokens.navy,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadii.md,
                          ),
                        ),
                        onPressed: () =>
                            Navigator.of(context).pop(_selectedDate),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: Text(
                          isArabic ? 'تأكيد الموعد' : 'Confirm Date',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: DealOneTokens.softTileBgOf(context),
                          foregroundColor: DealOneTokens.textPrimaryOf(context),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadii.md,
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          isArabic ? 'إلغاء' : 'Cancel',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _MonthNavButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DealOneTokens.softTileBgOf(context),
      borderRadius: AppRadii.sm,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: AppRadii.sm,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            size: 20,
            color: enabled
                ? DealOneTokens.textPrimaryOf(context)
                : DealOneTokens.textSecondaryOf(context)
                      .withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: DealOneTokens.textSecondaryOf(context),
          ),
        ),
      ],
    );
  }
}
