import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';

/// Dark Mode Bottom Sheet to Reschedule a Property Viewing.
class RescheduleViewingBottomSheet extends StatefulWidget {
  final PropertyViewing viewing;

  const RescheduleViewingBottomSheet({super.key, required this.viewing});

  @override
  State<RescheduleViewingBottomSheet> createState() =>
      _RescheduleViewingBottomSheetState();
}

class _RescheduleViewingBottomSheetState
    extends State<RescheduleViewingBottomSheet> {
  static const Color _amber = Color(0xFFF59E0B);
  static const List<String> _slots = [
    '10:00 ص',
    '12:00 م',
    '2:30 م',
    '4:00 م',
    '6:00 م',
    '8:00 م',
  ];
  static const List<int> _slotHours = [10, 12, 14, 16, 18, 20];
  static const List<int> _slotMinutes = [0, 0, 30, 0, 0, 0];

  late DateTime _selectedDate;
  int _selectedSlotIndex = 3;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _selectedDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: _amber,
            onPrimary: Color(0xFF111827),
            surface: Color(0xFF1A1D21),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _confirm() {
    final scheduled = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _slotHours[_selectedSlotIndex],
      _slotMinutes[_selectedSlotIndex],
    );
    Navigator.of(context).pop(
      RescheduleViewingParams(
        viewingId: widget.viewing.id,
        scheduledAt: scheduled,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + bottomInset),
      decoration: const BoxDecoration(
        color: Color(0xFF14171C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'تعديل موعد المعاينة',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.viewing.propertyTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1D21),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2A2F36)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    color: _amber,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'تغيير التاريخ',
                    style: TextStyle(
                      color: _amber,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'اختر الوقت المناسب',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(_slots.length, (i) {
              final selected = i == _selectedSlotIndex;
              return ChoiceChip(
                label: Text(_slots[i]),
                selected: selected,
                selectedColor: _amber,
                backgroundColor: const Color(0xFF1A1D21),
                side: BorderSide(
                  color: selected ? _amber : const Color(0xFF2A2F36),
                ),
                labelStyle: TextStyle(
                  color: selected ? const Color(0xFF111827) : Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
                onSelected: (_) => setState(() => _selectedSlotIndex = i),
              );
            }),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _noteController,
            style: const TextStyle(color: Colors.white),
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'ملاحظة اختيارية للوكيل العقاري...',
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
              filled: true,
              fillColor: const Color(0xFF1A1D21),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF2A2F36)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF2A2F36)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: _confirm,
              style: ElevatedButton.styleFrom(
                backgroundColor: _amber,
                foregroundColor: const Color(0xFF111827),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'تأكيد تعديل الموعد',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dark Mode Bottom Sheet to Cancel a Property Viewing.
class CancelViewingBottomSheet extends StatefulWidget {
  final PropertyViewing viewing;

  const CancelViewingBottomSheet({super.key, required this.viewing});

  @override
  State<CancelViewingBottomSheet> createState() =>
      _CancelViewingBottomSheetState();
}

class _CancelViewingBottomSheetState extends State<CancelViewingBottomSheet> {
  static const List<String> _quickReasons = [
    'تغيير في الجدول الزمني',
    'وجدت عقاراً آخر مناسباً',
    'سأقوم بحجز موعد جديد لاحقاً',
    'سبب آخر',
  ];

  String _selectedReason = _quickReasons.first;
  final TextEditingController _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _confirm() {
    final custom = _customController.text.trim();
    final reason = custom.isNotEmpty ? custom : _selectedReason;
    Navigator.of(context).pop(
      CancelViewingParams(viewingId: widget.viewing.id, reason: reason),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + bottomInset),
      decoration: const BoxDecoration(
        color: Color(0xFF14171C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'إلغاء موعد المعاينة',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'يرجى اختيار سبب الإلغاء لمساعدتنا في تحسين الخدمة:',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickReasons.map((reason) {
              final selected = reason == _selectedReason;
              return ChoiceChip(
                label: Text(reason),
                selected: selected,
                selectedColor: const Color(0xFFEF4444).withValues(alpha: 0.22),
                backgroundColor: const Color(0xFF1A1D21),
                side: BorderSide(
                  color: selected
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF2A2F36),
                ),
                labelStyle: TextStyle(
                  color: selected ? const Color(0xFFFCA5A5) : Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() => _selectedReason = reason),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _customController,
            style: const TextStyle(color: Colors.white),
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'تفاصيل إضافية (اختياري)...',
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
              filled: true,
              fillColor: const Color(0xFF1A1D21),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF2A2F36)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF2A2F36)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: const BorderSide(color: Color(0xFF2A2F36)),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('تراجع'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _confirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'تأكيد الإلغاء',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dark Mode Bottom Sheet to Rate a Completed Viewing.
class ViewingReviewBottomSheet extends StatefulWidget {
  final PropertyViewing viewing;

  const ViewingReviewBottomSheet({super.key, required this.viewing});

  @override
  State<ViewingReviewBottomSheet> createState() =>
      _ViewingReviewBottomSheetState();
}

class _ViewingReviewBottomSheetState extends State<ViewingReviewBottomSheet> {
  int _rating = 5;
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + bottomInset),
      decoration: const BoxDecoration(
        color: Color(0xFF14171C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'تقييم تجربة المعاينة',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final star = index + 1;
              return IconButton(
                onPressed: () => setState(() => _rating = star),
                icon: Icon(
                  star <= _rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: const Color(0xFFF59E0B),
                  size: 36,
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _commentController,
            style: const TextStyle(color: Colors.white),
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'شاركنا رأيك في العقار والوكيل العقاري...',
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
              filled: true,
              fillColor: const Color(0xFF1A1D21),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF2A2F36)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF2A2F36)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop((
                rating: _rating,
                comment: _commentController.text.trim(),
              )),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                foregroundColor: const Color(0xFF111827),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'إرسال التقييم',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
