import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';
import 'package:market_space/features/membership/presentation/providers/membership_providers.dart';

/// Dynamic, backend-configured onboarding application screen for any of the 6 sections.
/// All business activity types, fields, validation rules, and document requirements
/// come directly from `GET /api/v1/sections/:slug/onboarding-config`.
class SectionOnboardingPage extends ConsumerStatefulWidget {
  final String sectionSlug;

  const SectionOnboardingPage({super.key, required this.sectionSlug});

  @override
  ConsumerState<SectionOnboardingPage> createState() =>
      _SectionOnboardingPageState();
}

class _SectionOnboardingPageState extends ConsumerState<SectionOnboardingPage> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedActivityId;
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, dynamic> _formValues = {};
  final Map<String, String> _attachedDocs = {};
  String? _draftApplicationId;
  bool _hydratedExisting = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String key) {
    return _controllers.putIfAbsent(
      key,
      () => TextEditingController(text: (_formValues[key] ?? '').toString()),
    );
  }

  void _hydrateFromExisting(
    SectionOnboardingConfigEntity config,
    SectionMembershipItemEntity? existing,
  ) {
    if (_hydratedExisting) return;
    _hydratedExisting = true;
    final app = existing?.latestApplication;
    if (app != null) {
      _draftApplicationId = app.id;
      _selectedActivityId = app.activityTypeId;
      for (final entry in app.applicationData.entries) {
        _formValues[entry.key] = entry.value;
        if (entry.value is! bool) {
          _controllerFor(entry.key).text = entry.value?.toString() ?? '';
        }
      }
      for (final doc in app.documents) {
        _attachedDocs[doc.documentType] = doc.originalFileName;
      }
    } else if (config.activityTypes.isNotEmpty) {
      _selectedActivityId = config.activityTypes.first.id;
    }
  }

  Map<String, dynamic> _collectPayload(BusinessActivityTypeEntity activity) {
    final payload = <String, dynamic>{};
    for (final field in activity.fields) {
      if (field.type == 'checkbox') {
        payload[field.key] = _formValues[field.key] == true;
      } else if (field.type == 'select') {
        payload[field.key] = _formValues[field.key];
      } else {
        payload[field.key] = _controllerFor(field.key).text.trim();
      }
    }
    return payload;
  }

  Future<void> _handleSaveDraft(
    BusinessActivityTypeEntity activity,
    bool isArabic,
  ) async {
    final notifier = ref.read(membershipActionControllerProvider.notifier);
    final saved = await notifier.saveOrCreateDraft(
      sectionSlug: widget.sectionSlug,
      activityTypeId: activity.id,
      applicationData: _collectPayload(activity),
      existingApplicationId: _draftApplicationId,
    );
    if (!mounted) return;
    if (saved != null) {
      setState(() => _draftApplicationId = saved.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'تم حفظ المسودة بنجاح' : 'Draft saved successfully',
          ),
        ),
      );
    }
  }

  Future<void> _handleAttachDocument(
    BusinessActivityTypeEntity activity,
    DocumentRequirementConfig docReq,
    bool isArabic,
  ) async {
    final notifier = ref.read(membershipActionControllerProvider.notifier);
    String? appId = _draftApplicationId;
    if (appId == null) {
      final created = await notifier.saveOrCreateDraft(
        sectionSlug: widget.sectionSlug,
        activityTypeId: activity.id,
        applicationData: _collectPayload(activity),
      );
      if (created == null) return;
      appId = created.id;
      setState(() => _draftApplicationId = appId);
    }

    final fileName =
        '${docReq.documentType.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final uploaded = await notifier.attachDocument(
      applicationId: appId,
      documentType: docReq.documentType,
      originalFileName: fileName,
      mimeType: 'application/pdf',
      fileSizeBytes: 245760,
      fileUrl: 'private://memberships/${widget.sectionSlug}/$appId/$fileName',
    );
    if (!mounted) return;
    if (uploaded != null) {
      setState(() {
        _attachedDocs[docReq.documentType] = uploaded.originalFileName;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم إرفاق ${docReq.labelAr}'
                : 'Attached ${docReq.labelEn}',
          ),
        ),
      );
    }
  }

  Future<void> _handleSubmit(
    BusinessActivityTypeEntity activity,
    SectionMembershipItemEntity? existing,
    bool isArabic,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    // Validate required checkboxes & documents client-side before sending
    for (final field in activity.fields) {
      if (field.type == 'checkbox' &&
          field.required &&
          _formValues[field.key] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'يجب الموافقة على الشروط والأحكام أولاً'
                  : 'Please accept the terms and conditions first',
            ),
          ),
        );
        return;
      }
    }

    for (final docReq in activity.documents) {
      if (docReq.required && !_attachedDocs.containsKey(docReq.documentType)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'يرجى إرفاق المستند المطلوب: ${docReq.labelAr}'
                  : 'Please attach required document: ${docReq.labelEn}',
            ),
          ),
        );
        return;
      }
    }

    final notifier = ref.read(membershipActionControllerProvider.notifier);
    final payload = _collectPayload(activity);
    final isResubmit =
        existing?.status == SectionMembershipStatus.rejected ||
        existing?.status == SectionMembershipStatus.needsMoreInformation;

    String? appId = _draftApplicationId;
    if (!isResubmit) {
      final saved = await notifier.saveOrCreateDraft(
        sectionSlug: widget.sectionSlug,
        activityTypeId: activity.id,
        applicationData: payload,
        existingApplicationId: appId,
      );
      if (saved == null) return;
      appId = saved.id;
      setState(() => _draftApplicationId = appId);
    }

    if (appId == null) return;
    final submitted = await notifier.submit(
      applicationId: appId,
      isResubmit: isResubmit,
      applicationData: payload,
    );
    if (!mounted) return;
    if (submitted != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم إرسال طلب الانضمام للمراجعة بنجاح'
                : 'Application submitted for review',
          ),
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(RouteNames.myMemberships);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final configAsync = ref.watch(
      sectionOnboardingConfigProvider(widget.sectionSlug),
    );
    final existing = ref.watch(
      sectionMembershipBySlugProvider(widget.sectionSlug),
    );
    final actionState = ref.watch(membershipActionControllerProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        title: Text(
          configAsync.valueOrNull?.section.joinCta(isArabic) ??
              (isArabic
                  ? 'طلب الانضمام للقسم'
                  : 'Section Membership Application'),
        ),
      ),
      body: configAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator.adaptive()),
        error: (err, _) => DealOneErrorStateView(
          error: err.toString(),
          onRetry: () => ref.invalidate(
            sectionOnboardingConfigProvider(widget.sectionSlug),
          ),
        ),
        data: (config) {
          _hydrateFromExisting(config, existing);
          final selectedActivity = config.activityTypes.firstWhere(
            (a) => a.id == _selectedActivityId,
            orElse: () => config.activityTypes.first,
          );

          return Form(
            key: _formKey,
            child: ListView(
              padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 32),
              children: [
                Text(
                  isArabic
                      ? '1. اختر نوع النشاط التجاري'
                      : '1. Choose Business Activity',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: config.activityTypes.map((act) {
                    final selected = act.id == selectedActivity.id;
                    return ChoiceChip(
                      key: Key('activity_chip_${act.slug}'),
                      label: Text(act.name(isArabic)),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => _selectedActivityId = act.id);
                      },
                    );
                  }).toList(),
                ),
                if (selectedActivity.description(isArabic) != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    selectedActivity.description(isArabic)!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  isArabic
                      ? '2. بيانات النشاط والتواصل'
                      : '2. Business & Contact Information',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 10),
                ...selectedActivity.fields.map(
                  (field) => _buildDynamicField(context, field, isArabic),
                ),
                const SizedBox(height: 20),
                Text(
                  isArabic ? '3. مستندات التحقق' : '3. Verification Documents',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 10),
                ...selectedActivity.documents.map((docReq) {
                  final attached = _attachedDocs[docReq.documentType];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(borderRadius: AppRadii.md),
                    child: ListTile(
                      leading: Icon(
                        attached != null
                            ? Icons.check_circle_rounded
                            : Icons.upload_file_rounded,
                        color: attached != null
                            ? const Color(0xFF16A34A)
                            : DealOneTokens.navy,
                      ),
                      title: Text(
                        '${docReq.label(isArabic)}${docReq.required ? ' *' : ''}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        attached ??
                            (docReq.required
                                ? (isArabic
                                      ? 'مستند مطلوب'
                                      : 'Required document')
                                : (isArabic
                                      ? 'مستند اختياري'
                                      : 'Optional document')),
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: TextButton(
                        key: Key('attach_doc_${docReq.documentType}'),
                        onPressed: actionState.isBusy
                            ? null
                            : () => _handleAttachDocument(
                                selectedActivity,
                                docReq,
                                isArabic,
                              ),
                        child: Text(
                          attached != null
                              ? (isArabic ? 'تغيير' : 'Replace')
                              : (isArabic ? 'إرفاق' : 'Attach'),
                        ),
                      ),
                    ),
                  );
                }),
                if (actionState.error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    actionState.error!,
                    style: const TextStyle(
                      color: Color(0xFFDC2626),
                      fontSize: 12.5,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: actionState.isBusy
                            ? null
                            : () =>
                                  _handleSaveDraft(selectedActivity, isArabic),
                        child: Text(isArabic ? 'حفظ كمسودة' : 'Save Draft'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        key: const Key('submit_membership_application_btn'),
                        onPressed: actionState.isBusy
                            ? null
                            : () => _handleSubmit(
                                selectedActivity,
                                existing,
                                isArabic,
                              ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DealOneTokens.navy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        child: actionState.isBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isArabic
                                    ? 'إرسال الطلب للمراجعة'
                                    : 'Submit Application',
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDynamicField(
    BuildContext context,
    OnboardingFieldConfig field,
    bool isArabic,
  ) {
    if (field.type == 'checkbox') {
      return CheckboxListTile(
        key: Key('onboarding_field_${field.key}'),
        value: _formValues[field.key] == true,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          field.label(isArabic),
          style: const TextStyle(fontSize: 13),
        ),
        onChanged: (v) => setState(() => _formValues[field.key] = v == true),
      );
    }

    final controller = _controllerFor(field.key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: Key('onboarding_field_${field.key}'),
        controller: controller,
        maxLines: field.type == 'textarea' ? 3 : 1,
        keyboardType: field.type == 'phone'
            ? TextInputType.phone
            : field.type == 'email'
            ? TextInputType.emailAddress
            : field.type == 'number'
            ? TextInputType.number
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: '${field.label(isArabic)}${field.required ? ' *' : ''}',
          border: OutlineInputBorder(borderRadius: AppRadii.md),
        ),
        validator: (value) {
          final v = (value ?? '').trim();
          if (field.required && v.isEmpty) {
            return isArabic ? 'هذا الحقل مطلوب' : 'This field is required';
          }
          if (v.isNotEmpty &&
              field.minLength != null &&
              v.length < field.minLength!) {
            return isArabic
                ? 'الحد الأدنى ${field.minLength} أحرف'
                : 'Minimum ${field.minLength} characters';
          }
          return null;
        },
      ),
    );
  }
}
