import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/security/auth_action_guard.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_action_button.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_backend_notice_banner.dart';
import 'package:market_space/features/locations/domain/models/location_model.dart';
import 'package:market_space/features/locations/presentation/widgets/location_picker_widget.dart';

class RfqCreateSheet extends ConsumerStatefulWidget {
  final String? initialMaterials;

  const RfqCreateSheet({super.key, this.initialMaterials});

  static Future<void> show(BuildContext context, {String? initialMaterials}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RfqCreateSheet(initialMaterials: initialMaterials),
    );
  }

  @override
  ConsumerState<RfqCreateSheet> createState() => _RfqCreateSheetState();
}

class _RfqCreateSheetState extends ConsumerState<RfqCreateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  late final TextEditingController _materialsController;
  final _quantityController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  LocationModel _selectedLocation = const LocationModel();
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _materialsController = TextEditingController(
      text: widget.initialMaterials ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _materialsController.dispose();
    _quantityController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalization.of(context);
    final rfqState = ref.watch(rfqProvider);

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.rfqCreateTitle,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                if (!rfqState.isBackendSupported) ...[
                  const SizedBox(height: AppSpacing.md),
                  ActivityBackendNoticeBanner(
                    message: l10n.rfqBackendUnavailableNotice,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: l10n.rfqRequestTitleLabel,
                    hintText: l10n.rfqRequestTitleHint,
                    border: const OutlineInputBorder(borderRadius: AppRadii.md),
                  ),
                  validator: (v) {
                    final trimmed = v?.trim() ?? '';
                    if (trimmed.isEmpty) return l10n.rfqValidationTitleRequired;
                    if (trimmed.length < 3) {
                      return Directionality.of(context) == TextDirection.rtl
                          ? 'يجب أن يكون العنوان 3 أحرف على الأقل'
                          : 'Title must be at least 3 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _materialsController,
                  decoration: InputDecoration(
                    labelText: l10n.rfqMaterialsLabel,
                    hintText: l10n.rfqMaterialsHint,
                    border: const OutlineInputBorder(borderRadius: AppRadii.md),
                  ),
                  validator: (v) {
                    final trimmed = v?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return l10n.rfqValidationMaterialsRequired;
                    }
                    if (trimmed.length < 2) {
                      return Directionality.of(context) == TextDirection.rtl
                          ? 'يرجى إدخال اسم المادة (حرفين على الأقل)'
                          : 'Materials must be at least 2 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _quantityController,
                  decoration: InputDecoration(
                    labelText: l10n.rfqQuantityLabel,
                    hintText: l10n.rfqQuantityHint,
                    border: const OutlineInputBorder(borderRadius: AppRadii.md),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.rfqValidationQuantityRequired
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                LocationPickerWidget(
                  title: l10n.rfqDeliveryLocationLabel,
                  value: _selectedLocation,
                  isAddressRequired: true,
                  onChanged: (loc) {
                    setState(() {
                      _selectedLocation = loc;
                      _locationController.text = loc.displayAddress;
                      if (_locationController.text.trim().length >= 3) {
                        _locationError = null;
                      }
                    });
                  },
                ),
                if (_locationError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _locationError!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.rfqDescriptionLabel,
                    hintText: l10n.rfqDescriptionHint,
                    border: const OutlineInputBorder(borderRadius: AppRadii.md),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.rfqAttachmentsNote,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
                if (rfqState.mutationError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Builder(
                    builder: (context) {
                      final presented = ErrorPresenter.present(
                        rfqState.mutationError!,
                        isArabic:
                            Directionality.of(context) == TextDirection.rtl,
                      );
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.error.withValues(alpha: 0.08),
                          borderRadius: AppRadii.md,
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.error.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          presented.message,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: ActivityActionButton(
                    label: l10n.rfqSubmitAction,
                    isLoading: rfqState.isMutating,
                    onPressed: rfqState.isBackendSupported
                        ? () async {
                            if (!AuthActionGuard.requireAuth(context, ref)) {
                              return;
                            }
                            final isArabic =
                                Directionality.of(context) == TextDirection.rtl;
                            final locText = _locationController.text.trim();
                            final formValid =
                                _formKey.currentState?.validate() ?? false;
                            if (locText.length < 3) {
                              setState(() {
                                _locationError = isArabic
                                    ? 'يرجى تحديد موقع التسليم (3 أحرف على الأقل)'
                                    : 'Please select a delivery location (at least 3 characters)';
                              });
                              return;
                            }
                            if (!formValid) return;
                            final ok = await ref
                                .read(rfqProvider.notifier)
                                .createRfq(
                                  CreateRfqPayload(
                                    title: _titleController.text.trim(),
                                    materials: _materialsController.text.trim(),
                                    quantity: _quantityController.text.trim(),
                                    deliveryLocation: locText,
                                    description:
                                        _descriptionController.text
                                            .trim()
                                            .isEmpty
                                        ? null
                                        : _descriptionController.text.trim(),
                                  ),
                                );
                            if (ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isArabic
                                        ? 'تم إرسال طلب عرض السعر بنجاح'
                                        : 'Price request submitted successfully',
                                  ),
                                ),
                              );
                              Navigator.pop(context);
                            }
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
