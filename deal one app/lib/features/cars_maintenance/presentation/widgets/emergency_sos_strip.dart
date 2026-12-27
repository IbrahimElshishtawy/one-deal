import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/presentation/theme/automotive_dark_tokens.dart';

/// Module 2: "🚨 طوارئ الطريق" Emergency Roadside Assistance SOS Strip.
///
/// Sleek dark crimson card with subtle red-orange glow border and 3 quick-action chips:
/// 1. ونش إنقاذ (Towing)
/// 2. توصيل بنزين (Fuel Delivery)
/// 3. شحن بطارية (Battery Jumpstart)
class EmergencySosStrip extends StatelessWidget {
  final List<EmergencySosOption> options;
  final ValueChanged<EmergencySosOption> onOptionTap;

  const EmergencySosStrip({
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
          color: AutomotiveDarkTokens.sosBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AutomotiveDarkTokens.sosBorder),
          boxShadow: [
            BoxShadow(
              color: AutomotiveDarkTokens.sosAccent.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.emergency_rounded,
                  color: AutomotiveDarkTokens.sosAccent,
                  size: 18,
                ),
                SizedBox(width: 6),
                Text(
                  'طوارئ الطريق',
                  style: TextStyle(
                    color: AutomotiveDarkTokens.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (int i = 0; i < options.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Material(
                      color: AutomotiveDarkTokens.sosChipBg,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () => onOptionTap(options[i]),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AutomotiveDarkTokens.sosChipBorder,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _iconForSos(options[i].type),
                                size: 20,
                                color: AutomotiveDarkTokens.sosAccent,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                options[i].labelAr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AutomotiveDarkTokens.textPrimary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForSos(SosServiceType type) {
    switch (type) {
      case SosServiceType.towing:
        return Icons.local_shipping_rounded;
      case SosServiceType.fuel:
        return Icons.local_gas_station_rounded;
      case SosServiceType.battery:
        return Icons.battery_charging_full_rounded;
    }
  }
}

/// Interactive SOS Confirmation & GPS Dispatch Bottom Sheet.
Future<void> showEmergencySosDispatchSheet(
  BuildContext context, {
  required EmergencySosOption option,
  required String locationLabel,
  required Future<SosDispatchResult> Function(String phone, String notes)
      onConfirmDispatch,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AutomotiveDarkTokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _EmergencySosSheetBody(
      option: option,
      locationLabel: locationLabel,
      onConfirmDispatch: onConfirmDispatch,
    ),
  );
}

class _EmergencySosSheetBody extends StatefulWidget {
  final EmergencySosOption option;
  final String locationLabel;
  final Future<SosDispatchResult> Function(String phone, String notes)
      onConfirmDispatch;

  const _EmergencySosSheetBody({
    required this.option,
    required this.locationLabel,
    required this.onConfirmDispatch,
  });

  @override
  State<_EmergencySosSheetBody> createState() => _EmergencySosSheetBodyState();
}

class _EmergencySosSheetBodyState extends State<_EmergencySosSheetBody> {
  final _phoneCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _isSubmitting = false;
  SosDispatchResult? _result;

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
      final res = await widget.onConfirmDispatch(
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
                    'تم إرسال طلب ${widget.option.labelAr}',
                    style: const TextStyle(
                      color: AutomotiveDarkTokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _result!.statusMessageAr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AutomotiveDarkTokens.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'رقم الطلب: ${_result!.requestId}',
                    style: const TextStyle(
                      color: AutomotiveDarkTokens.amber,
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
                        backgroundColor: AutomotiveDarkTokens.amber,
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
                        color: AutomotiveDarkTokens.border,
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
                          color: AutomotiveDarkTokens.sosAccent.withValues(
                            alpha: 0.16,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.emergency_rounded,
                          color: AutomotiveDarkTokens.sosAccent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'طلب طوارئ: ${widget.option.labelAr}',
                              style: const TextStyle(
                                color: AutomotiveDarkTokens.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'وقت الوصول المتوقع: ${widget.option.etaMinutesAr} • ${widget.locationLabel}',
                              style: const TextStyle(
                                color: AutomotiveDarkTokens.textMuted,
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
                      color: AutomotiveDarkTokens.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(
                      color: AutomotiveDarkTokens.textPrimary,
                      fontSize: 13.5,
                    ),
                    decoration: InputDecoration(
                      hintText: 'رقم الهاتف للتواصل الفوري (اختياري)',
                      hintStyle: const TextStyle(
                        color: AutomotiveDarkTokens.textMuted,
                        fontSize: 12.5,
                      ),
                      filled: true,
                      fillColor: AutomotiveDarkTokens.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AutomotiveDarkTokens.border,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    style: const TextStyle(
                      color: AutomotiveDarkTokens.textPrimary,
                      fontSize: 13.5,
                    ),
                    decoration: InputDecoration(
                      hintText: 'وصف مختصر للموقع أو العطل (اختياري)',
                      hintStyle: const TextStyle(
                        color: AutomotiveDarkTokens.textMuted,
                        fontSize: 12.5,
                      ),
                      filled: true,
                      fillColor: AutomotiveDarkTokens.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AutomotiveDarkTokens.border,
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
                        backgroundColor: AutomotiveDarkTokens.sosAccent,
                        foregroundColor: Colors.white,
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
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.my_location_rounded, size: 18),
                      label: Text(
                        _isSubmitting
                            ? 'جاري إرسال موقعك...'
                            : 'تأكيد وإرسال أقرب وحدة إنقاذ',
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
