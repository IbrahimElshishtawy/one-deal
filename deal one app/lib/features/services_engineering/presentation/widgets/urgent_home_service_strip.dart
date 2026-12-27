import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Module 3: "🚨 خدمة فورية للمنزل" Urgent Home Service Quick-Action Strip.
///
/// 3 quick-action chips:
/// 1. سباك فوري
/// 2. كهربائي طوارئ
/// 3. صيانة تكييف
class UrgentHomeServiceStrip extends StatelessWidget {
  final List<UrgentServiceOption> options;
  final ValueChanged<UrgentServiceOption> onOptionTap;

  const UrgentHomeServiceStrip({
    super.key,
    required this.options,
    required this.onOptionTap,
  });

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(
          color: ServicesDarkTokens.urgentBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ServicesDarkTokens.urgentBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.emergency_rounded,
                  color: ServicesDarkTokens.urgentRed,
                  size: 18,
                ),
                SizedBox(width: 6),
                Text(
                  'خدمة فورية للمنزل',
                  style: TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: options.map((opt) {
                  final iconData = _iconForType(opt.type);
                  final iconColor = _colorForType(opt.type);
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Material(
                      color: ServicesDarkTokens.urgentChipBg,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        onTap: () => onOptionTap(opt),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: ServicesDarkTokens.urgentChipBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(iconData, size: 15, color: iconColor),
                              const SizedBox(width: 6),
                              Text(
                                opt.labelAr,
                                style: const TextStyle(
                                  color: ServicesDarkTokens.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForType(UrgentServiceType type) {
    switch (type) {
      case UrgentServiceType.plumber:
        return Icons.build_rounded;
      case UrgentServiceType.electrician:
        return Icons.bolt_rounded;
      case UrgentServiceType.acMaintenance:
        return Icons.ac_unit_rounded;
    }
  }

  Color _colorForType(UrgentServiceType type) {
    switch (type) {
      case UrgentServiceType.plumber:
        return const Color(0xFF94A3B8);
      case UrgentServiceType.electrician:
        return ServicesDarkTokens.amber;
      case UrgentServiceType.acMaintenance:
        return const Color(0xFF38BDF8);
    }
  }
}

/// Fast Urgent Home Service Booking Bottom Sheet.
Future<void> showUrgentServiceBookingSheet(
  BuildContext context, {
  required UrgentServiceOption option,
  required String locationLabel,
  required Future<UrgentServiceBookingResult> Function(
    String phone,
    String notes,
  )
  onConfirmBooking,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ServicesDarkTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _UrgentBookingSheetBody(
      option: option,
      locationLabel: locationLabel,
      onConfirmBooking: onConfirmBooking,
    ),
  );
}

class _UrgentBookingSheetBody extends StatefulWidget {
  final UrgentServiceOption option;
  final String locationLabel;
  final Future<UrgentServiceBookingResult> Function(String phone, String notes)
  onConfirmBooking;

  const _UrgentBookingSheetBody({
    required this.option,
    required this.locationLabel,
    required this.onConfirmBooking,
  });

  @override
  State<_UrgentBookingSheetBody> createState() =>
      _UrgentBookingSheetBodyState();
}

class _UrgentBookingSheetBodyState extends State<_UrgentBookingSheetBody> {
  final _phoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _isSubmitting = false;
  UrgentServiceBookingResult? _result;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final res = await widget.onConfirmBooking(
        _phoneCtrl.text.trim(),
        _notesCtrl.text.trim(),
      );
      if (mounted) {
        setState(() {
          _result = res;
          _isSubmitting = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 20 + bottomInset),
      child: SingleChildScrollView(
        child: _result != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF22C55E),
                    size: 52,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'تم تأكيد طلب ${widget.option.labelAr}',
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _result!.statusMessageAr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: ServicesDarkTokens.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'رقم الحجز: ${_result!.bookingId}',
                    style: const TextStyle(
                      color: ServicesDarkTokens.amber,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ServicesDarkTokens.amber,
                        foregroundColor: const Color(0xFF111317),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'حسناً',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: ServicesDarkTokens.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: ServicesDarkTokens.amber.withValues(
                            alpha: 0.16,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.handyman_rounded,
                          color: ServicesDarkTokens.amber,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'حجز فوري: ${widget.option.labelAr}',
                              style: const TextStyle(
                                color: ServicesDarkTokens.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'الوصول خلال ${widget.option.etaMinutesAr} • ${widget.locationLabel}',
                              style: const TextStyle(
                                color: ServicesDarkTokens.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.option.descriptionAr,
                    style: const TextStyle(
                      color: ServicesDarkTokens.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontSize: 13.5,
                    ),
                    decoration: InputDecoration(
                      hintText: 'رقم الهاتف للتواصل (اختياري)',
                      hintStyle: const TextStyle(
                        color: ServicesDarkTokens.textMuted,
                        fontSize: 12.5,
                      ),
                      filled: true,
                      fillColor: ServicesDarkTokens.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: ServicesDarkTokens.border,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontSize: 13.5,
                    ),
                    decoration: InputDecoration(
                      hintText: 'العنوان وتفاصيل العطل (اختياري)',
                      hintStyle: const TextStyle(
                        color: ServicesDarkTokens.textMuted,
                        fontSize: 12.5,
                      ),
                      filled: true,
                      fillColor: ServicesDarkTokens.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: ServicesDarkTokens.border,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ServicesDarkTokens.amber,
                        foregroundColor: const Color(0xFF111317),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF111317),
                              ),
                            )
                          : const Icon(Icons.flash_on_rounded, size: 18),
                      label: Text(
                        _isSubmitting
                            ? 'جاري إرسال الطلب...'
                            : 'تأكيد طلب الزيارة الفورية',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
