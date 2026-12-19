import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

class RealEstateRentalRequestPayload {
  final DateTime moveInDate;
  final int leaseDurationMonths;
  final String? notes;

  const RealEstateRentalRequestPayload({
    required this.moveInDate,
    required this.leaseDurationMonths,
    this.notes,
  });
}

/// Bottom sheet for submitting a structured rental request
/// matching backend `CreateRentalRequestDto`.
class RealEstateRentalRequestSheet extends StatefulWidget {
  final Future<bool> Function(RealEstateRentalRequestPayload payload) onSubmit;

  const RealEstateRentalRequestSheet({super.key, required this.onSubmit});

  static Future<bool?> show(
    BuildContext context, {
    required Future<bool> Function(RealEstateRentalRequestPayload payload)
    onSubmit,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => RealEstateRentalRequestSheet(onSubmit: onSubmit),
    );
  }

  @override
  State<RealEstateRentalRequestSheet> createState() =>
      _RealEstateRentalRequestSheetState();
}

class _RealEstateRentalRequestSheetState
    extends State<RealEstateRentalRequestSheet> {
  final _notesController = TextEditingController();
  DateTime _moveInDate = DateTime.now().add(const Duration(days: 7));
  int _leaseDurationMonths = 12;
  bool _submitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickMoveInDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveInDate,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null && mounted) {
      setState(() => _moveInDate = picked);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final ok = await widget.onSubmit(
      RealEstateRentalRequestPayload(
        moveInDate: _moveInDate,
        leaseDurationMonths: _leaseDurationMonths,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      ),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final dateStr =
        '${_moveInDate.year}-${_moveInDate.month.toString().padLeft(2, '0')}-${_moveInDate.day.toString().padLeft(2, '0')}';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isArabic ? 'طلب إيجار' : 'Rental Request',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: _pickMoveInDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 16),
            label: Text(
              isArabic
                  ? 'تاريخ الانتقال: $dateStr'
                  : 'Move-in Date: $dateStr',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [6, 12, 24]
                .map(
                  (months) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        selected: _leaseDurationMonths == months,
                        onSelected: (_) =>
                            setState(() => _leaseDurationMonths = months),
                        label: Text(
                          isArabic ? '$months شهر' : '${months}mo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _notesController,
            maxLines: 2,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: isArabic ? 'ملاحظات (اختياري)' : 'Notes (optional)',
              border: OutlineInputBorder(borderRadius: AppRadii.md),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(isArabic ? 'إرسال طلب الإيجار' : 'Send Rental Request'),
          ),
        ],
      ),
    );
  }
}
