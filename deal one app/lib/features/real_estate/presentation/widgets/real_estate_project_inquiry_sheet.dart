import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

class RealEstateProjectInquiryPayload {
  final String? preferredPlan;
  final String? notes;

  const RealEstateProjectInquiryPayload({
    this.preferredPlan,
    this.notes,
  });
}

/// Bottom sheet for submitting a developer payment-plan inquiry
/// matching backend `CreateProjectInquiryDto` (`PAYMENT_PLAN_INQUIRY`).
class RealEstateProjectInquirySheet extends StatefulWidget {
  final Future<bool> Function(RealEstateProjectInquiryPayload payload) onSubmit;

  const RealEstateProjectInquirySheet({super.key, required this.onSubmit});

  static Future<bool?> show(
    BuildContext context, {
    required Future<bool> Function(RealEstateProjectInquiryPayload payload)
    onSubmit,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => RealEstateProjectInquirySheet(onSubmit: onSubmit),
    );
  }

  @override
  State<RealEstateProjectInquirySheet> createState() =>
      _RealEstateProjectInquirySheetState();
}

class _RealEstateProjectInquirySheetState
    extends State<RealEstateProjectInquirySheet> {
  final _planController = TextEditingController();
  final _notesController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _planController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final ok = await widget.onSubmit(
      RealEstateProjectInquiryPayload(
        preferredPlan: _planController.text.trim().isEmpty
            ? null
            : _planController.text.trim(),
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
            isArabic ? 'طلب خطة سداد' : 'Request Payment Plan',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _planController,
            maxLength: 200,
            decoration: InputDecoration(
              labelText: isArabic
                  ? 'خطة السداد المفضلة (اختياري)'
                  : 'Preferred Plan (optional)',
              border: OutlineInputBorder(borderRadius: AppRadii.md),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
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
                : Text(isArabic ? 'إرسال الطلب' : 'Send Inquiry'),
          ),
        ],
      ),
    );
  }
}
