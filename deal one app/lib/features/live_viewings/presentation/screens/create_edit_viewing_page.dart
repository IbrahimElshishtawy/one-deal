import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

class CreateEditViewingPage extends ConsumerStatefulWidget {
  final PropertyViewingEntity? existingViewing;
  final String? preselectedPropertyId;

  const CreateEditViewingPage({
    super.key,
    this.existingViewing,
    this.preselectedPropertyId,
  });

  bool get isEditMode => existingViewing != null;

  @override
  ConsumerState<CreateEditViewingPage> createState() =>
      _CreateEditViewingPageState();
}

class _CreateEditViewingPageState extends ConsumerState<CreateEditViewingPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _meetingUrlCtrl = TextEditingController();
  final _instructionsCtrl = TextEditingController();
  final _capacityCtrl = TextEditingController(text: '10');

  PropertyViewingType _viewingType = PropertyViewingType.physical;
  late String _scheduledDate;
  String _startTime = '14:00';
  String _endTime = '15:30';

  List<SellerListingItemEntity> _eligibleProperties = [];
  bool _loadingProperties = true;
  String? _propertiesError;
  String? _selectedPropertyId;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingViewing;
    if (existing != null) {
      _selectedPropertyId = existing.propertyId;
      _titleCtrl.text = existing.title;
      _descCtrl.text = existing.description ?? '';
      _locationCtrl.text = existing.location;
      _meetingUrlCtrl.text = existing.meetingUrl ?? '';
      _instructionsCtrl.text = existing.meetingInstructions ?? '';
      _capacityCtrl.text = existing.capacity.toString();
      _viewingType = existing.viewingType;
      _scheduledDate = existing.scheduledDate;
      _startTime = existing.startTime;
      _endTime = existing.endTime;
      _loadingProperties = false;
    } else {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      _scheduledDate = DateFormat('yyyy-MM-dd').format(tomorrow);
      _selectedPropertyId = widget.preselectedPropertyId;
      _loadSellerProperties();
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _meetingUrlCtrl.dispose();
    _instructionsCtrl.dispose();
    _capacityCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSellerProperties() async {
    setState(() {
      _loadingProperties = true;
      _propertiesError = null;
    });
    try {
      final res = await ref
          .read(sellerCenterRepositoryProvider)
          .getSellerListings(status: 'active', limit: 50);
      final eligible = res.items.where((item) {
        final isPublished = item.moderationStatus == 'approved' &&
            item.publicationStatus == 'published' &&
            item.availabilityStatus == 'available';
        final slug = item.categorySlug.toLowerCase();
        final parentEn = (item.parentCategoryNameEn ?? '').toLowerCase();
        final isRealEstate = slug.contains('real-estate') ||
            slug.contains('apartment') ||
            slug.contains('villa') ||
            slug.contains('chalet') ||
            slug.contains('land') ||
            slug.contains('commercial') ||
            parentEn.contains('real estate');
        return isPublished && isRealEstate;
      }).toList();

      if (!mounted) return;
      setState(() {
        _eligibleProperties = eligible;
        if (_selectedPropertyId == null && eligible.isNotEmpty) {
          _selectedPropertyId = eligible.first.id;
          _autoFillFromProperty(eligible.first);
        } else if (_selectedPropertyId != null) {
          final found = eligible.where((e) => e.id == _selectedPropertyId);
          if (found.isNotEmpty) _autoFillFromProperty(found.first);
        }
        _loadingProperties = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _propertiesError = e.toString();
        _loadingProperties = false;
      });
    }
  }

  void _autoFillFromProperty(SellerListingItemEntity property) {
    if (_titleCtrl.text.trim().isEmpty) {
      _titleCtrl.text = 'معاينة: ${property.title}';
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(_scheduledDate) ??
        now.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 180)),
    );
    if (picked != null) {
      setState(() {
        _scheduledDate = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final parts = (isStart ? _startTime : _endTime).split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 14,
      minute: int.tryParse(parts[1]) ?? 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      final formatted =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isStart) {
          _startTime = formatted;
        } else {
          _endTime = formatted;
        }
      });
    }
  }

  Future<void> _submit(bool isArabic) async {
    if (!_formKey.currentState!.validate()) return;
    if (!widget.isEditMode &&
        (_selectedPropertyId == null || _selectedPropertyId!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'يرجى اختيار العقار أولاً' : 'Please select a property',
          ),
        ),
      );
      return;
    }

    final capacity = int.tryParse(_capacityCtrl.text.trim()) ?? 10;
    setState(() => _submitting = true);
    try {
      final repo = ref.read(liveViewingsRepositoryProvider);
      PropertyViewingEntity saved;
      if (widget.isEditMode) {
        saved = await repo.updateViewing(
          widget.existingViewing!.id,
          UpdateViewingRequest(
            title: _titleCtrl.text,
            description: _descCtrl.text,
            viewingType: _viewingType,
            scheduledDate: _scheduledDate,
            startTime: _startTime,
            endTime: _endTime,
            location: _locationCtrl.text.trim().isNotEmpty
                ? _locationCtrl.text
                : null,
            meetingUrl: _meetingUrlCtrl.text,
            meetingInstructions: _instructionsCtrl.text,
            capacity: capacity,
          ),
        );
        ref.invalidate(viewingDetailProvider(saved.id));
      } else {
        saved = await repo.createViewing(
          CreateViewingRequest(
            propertyId: _selectedPropertyId!,
            title: _titleCtrl.text,
            description: _descCtrl.text,
            viewingType: _viewingType,
            scheduledDate: _scheduledDate,
            startTime: _startTime,
            endTime: _endTime,
            location: _locationCtrl.text,
            meetingUrl: _meetingUrlCtrl.text,
            meetingInstructions: _instructionsCtrl.text,
            capacity: capacity,
          ),
        );
      }

      ref.read(liveViewingsControllerProvider.notifier).upsertViewingLocally(saved);
      ref.read(sellerViewingsControllerProvider.notifier).load(refresh: true);
      ref.invalidate(propertyUpcomingViewingsProvider(saved.propertyId));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.successGreen,
          content: Text(
            widget.isEditMode
                ? (isArabic ? 'تم تحديث المعاينة بنجاح' : 'Viewing updated')
                : (isArabic ? 'تم إنشاء المعاينة بنجاح' : 'Viewing created'),
          ),
        ),
      );
      context.pop(saved);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(ErrorPresenter.present(e, isArabic: isArabic).message),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          widget.isEditMode
              ? (isArabic ? 'تعديل المعاينة' : 'Edit Property Viewing')
              : (isArabic ? 'إنشاء معاينة حية' : 'Create Property Viewing'),
          style: TextStyle(
            color: DealOneTokens.textPrimaryOf(context),
            fontWeight: FontWeight.w800,
            fontSize: 16.5,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!widget.isEditMode) ...[
              Text(
                isArabic ? 'اختر العقار المنشور' : 'Select Published Property',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              if (_loadingProperties)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_propertiesError != null)
                Text(
                  _propertiesError!,
                  style: const TextStyle(color: DealOneTokens.dangerRed),
                )
              else if (_eligibleProperties.isEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: DealOneTokens.cardDecoration(context),
                  child: Text(
                    isArabic
                        ? 'لا توجد لديك عقارات منشورة ومتاحة حالياً. انشر عقاراً أولاً ثم أضف معاينة له.'
                        : 'You have no published available real estate properties yet.',
                    style: TextStyle(
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _selectedPropertyId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: DealOneTokens.cardSurfaceOf(context),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: _eligibleProperties
                      .map(
                        (p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            '${p.title} (${NumberFormat('#,###').format(p.price)} ${p.currency})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() => _selectedPropertyId = value);
                    final chosen =
                        _eligibleProperties.where((e) => e.id == value);
                    if (chosen.isNotEmpty) _autoFillFromProperty(chosen.first);
                  },
                ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: isArabic ? 'عنوان المعاينة' : 'Viewing Title',
                filled: true,
                fillColor: DealOneTokens.cardSurfaceOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? (isArabic ? 'أدخل عنواناً واضحاً' : 'Enter a valid title')
                  : null,
            ),
            const SizedBox(height: 14),
            Text(
              isArabic ? 'نوع المعاينة' : 'Viewing Type',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PropertyViewingType.values
                  .map(
                    (t) => ChoiceChip(
                      label: Text(t.label(isArabic: isArabic)),
                      selected: _viewingType == t,
                      onSelected: (_) => setState(() => _viewingType = t),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(_scheduledDate),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(isStart: true),
                    icon: const Icon(Icons.schedule_rounded, size: 16),
                    label: Text(_startTime),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(isStart: false),
                    icon: const Icon(Icons.schedule_rounded, size: 16),
                    label: Text(_endTime),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _capacityCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: isArabic ? 'السعة المتاحة (عدد المقاعد)' : 'Capacity',
                filled: true,
                fillColor: DealOneTokens.cardSurfaceOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                if (n == null || n < 1 || n > 200) {
                  return isArabic
                      ? 'أدخل عدداً بين 1 و200'
                      : 'Enter a number between 1 and 200';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _locationCtrl,
              decoration: InputDecoration(
                labelText: isArabic
                    ? 'موقع المعاينة (اختياري — يُحمّل من العقار تلقائياً)'
                    : 'Location (optional — auto-filled from property)',
                filled: true,
                fillColor: DealOneTokens.cardSurfaceOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (_viewingType != PropertyViewingType.physical) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _meetingUrlCtrl,
                decoration: InputDecoration(
                  labelText: isArabic
                      ? 'رابط الجلسة / الجولة الافتراضية (https://...)'
                      : 'Meeting / Virtual Tour HTTPS URL',
                  filled: true,
                  fillColor: DealOneTokens.cardSurfaceOf(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: _instructionsCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: isArabic
                    ? 'تعليمات الحضور'
                    : 'Attendance Instructions',
                filled: true,
                fillColor: DealOneTokens.cardSurfaceOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: isArabic ? 'وصف إضافي' : 'Description',
                filled: true,
                fillColor: DealOneTokens.cardSurfaceOf(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: _submitting ? null : () => _submit(isArabic),
              style: ElevatedButton.styleFrom(
                backgroundColor: DealOneTokens.navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      widget.isEditMode
                          ? (isArabic ? 'حفظ التعديلات' : 'Save Changes')
                          : (isArabic ? 'نشر المعاينة' : 'Publish Viewing'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
