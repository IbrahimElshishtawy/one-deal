import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Full-screen 3-step wizard for creating or editing a Building Materials RFQ
/// (Request for Quotation) wired directly to `POST /api/v1/rfqs` and
/// `PATCH /api/v1/rfqs/:id` (with backend-enforced 3-hour edit window).
class CreateBuildingMaterialsRfqPage extends ConsumerStatefulWidget {
  final RfqRequestEntity? existingRfq;

  const CreateBuildingMaterialsRfqPage({super.key, this.existingRfq});

  @override
  ConsumerState<CreateBuildingMaterialsRfqPage> createState() =>
      _CreateBuildingMaterialsRfqPageState();
}

class _EditableBoqItem {
  final TextEditingController nameController;
  final TextEditingController quantityController;
  final TextEditingController specController;
  String unit;

  _EditableBoqItem({
    String name = '',
    String quantity = '1',
    String spec = '',
    this.unit = 'طن',
  }) : nameController = TextEditingController(text: name),
       quantityController = TextEditingController(text: quantity),
       specController = TextEditingController(text: spec);

  void dispose() {
    nameController.dispose();
    quantityController.dispose();
    specController.dispose();
  }
}

class _CreateBuildingMaterialsRfqPageState
    extends ConsumerState<CreateBuildingMaterialsRfqPage> {
  int _currentStep = 0;
  bool _submitting = false;
  bool _fetchingGps = false;
  String? _validationError;

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime? _requiredByDate;

  final List<_EditableBoqItem> _items = [];

  static const List<String> _quickMaterials = [
    'حديد تسليح',
    'أسمنت بورتلاندي',
    'طوب أحمر',
    'رمل وزلط',
    'كابلات كهربائية',
    'مواسير سباكة',
    'دهانات وعوازل',
    'جبس بورد',
  ];

  static const List<String> _units = [
    'طن',
    'شيكارة',
    'ألف طوبة',
    'متر مكعب',
    'متر مربع',
    'متر طولي',
    'لفة',
    'جردل',
    'قطعة',
  ];

  bool get _isEditMode => widget.existingRfq != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRfq;
    if (existing != null) {
      _titleController.text = existing.title;
      _descriptionController.text = existing.projectDescription ?? '';
      _locationController.text = existing.deliveryLocation;
      _items.add(
        _EditableBoqItem(
          name: existing.materialsSummary.isNotEmpty
              ? existing.materialsSummary
              : existing.title,
          quantity: '1',
          unit: 'طن',
        ),
      );
    } else {
      _items.add(_EditableBoqItem());
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  String _formatDateIso(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _requiredByDate ?? now.add(const Duration(days: 3));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _requiredByDate = picked);
    }
  }

  Future<void> _detectGpsLocation() async {
    if (_fetchingGps) return;
    setState(() {
      _fetchingGps = true;
      _validationError = null;
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) {
          setState(
            () => _validationError = 'خدمة تحديد الموقع (GPS) غير مفعلة على الجهاز',
          );
        }
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          setState(
            () => _validationError =
                'تم رفض صلاحية الموقع — يمكنك كتابة عنوان المشروع يدوياً',
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (mounted) {
        _locationController.text =
            'موقع المشروع (GPS: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)})';
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _validationError =
              'تعذر تحديد الموقع تلقائياً — يرجى كتابة العنوان يدوياً',
        );
      }
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
    }
  }

  bool _validateStep(int step) {
    setState(() => _validationError = null);
    if (step == 0) {
      if (_titleController.text.trim().length < 3) {
        setState(
          () => _validationError = 'يرجى إدخال عنوان واضح لطلب التسعير (3 أحرف على الأقل)',
        );
        return false;
      }
      if (_descriptionController.text.trim().length < 5) {
        setState(
          () => _validationError = 'يرجى كتابة وصف مختصر للمشروع أو التوريد (5 أحرف على الأقل)',
        );
        return false;
      }
      if (_items.isEmpty) {
        setState(() => _validationError = 'يرجى إضافة بند واحد على الأقل');
        return false;
      }
      for (var i = 0; i < _items.length; i++) {
        final item = _items[i];
        if (item.nameController.text.trim().length < 2) {
          setState(
            () => _validationError = 'يرجى إدخال اسم المادة في البند رقم ${i + 1}',
          );
          return false;
        }
        final qty = double.tryParse(item.quantityController.text.trim());
        if (qty == null || qty <= 0) {
          setState(
            () => _validationError = 'يرجى إدخال كمية صحيحة في البند رقم ${i + 1}',
          );
          return false;
        }
      }
      return true;
    }

    if (step == 1) {
      if (_locationController.text.trim().length < 3) {
        setState(
          () => _validationError = 'يرجى تحديد موقع التسليم أو عنوان المشروع',
        );
        return false;
      }
      return true;
    }
    return true;
  }

  void _nextStep() {
    if (!_validateStep(_currentStep)) return;
    if (_currentStep < 2) {
      setState(() => _currentStep++);
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _validationError = null;
        _currentStep--;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  List<RfqItemPayload> _buildItemPayloads() {
    return _items.map((item) {
      final qty = double.tryParse(item.quantityController.text.trim()) ?? 1;
      return RfqItemPayload(
        name: item.nameController.text.trim(),
        specification: item.specController.text.trim().isEmpty
            ? null
            : item.specController.text.trim(),
        quantity: qty,
        unit: item.unit,
      );
    }).toList();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_validateStep(0) || !_validateStep(1)) return;

    setState(() {
      _submitting = true;
      _validationError = null;
    });

    final itemsPayload = _buildItemPayloads();
    final dateStr = _requiredByDate != null
        ? _formatDateIso(_requiredByDate!)
        : null;
    final notesStr = _notesController.text.trim().isEmpty
        ? null
        : _notesController.text.trim();

    bool ok;
    if (_isEditMode) {
      ok = await ref
          .read(rfqProvider.notifier)
          .updateRfq(
            widget.existingRfq!.id,
            UpdateRfqPayload(
              title: _titleController.text.trim(),
              description: _descriptionController.text.trim(),
              deliveryLocation: _locationController.text.trim(),
              requiredByDate: dateStr,
              additionalNotes: notesStr,
              items: itemsPayload,
            ),
          );
    } else {
      ok = await ref
          .read(rfqProvider.notifier)
          .createRfq(
            CreateRfqPayload(
              title: _titleController.text.trim(),
              description: _descriptionController.text.trim(),
              deliveryLocation: _locationController.text.trim(),
              requiredByDate: dateStr,
              additionalNotes: notesStr,
              items: itemsPayload,
            ),
          );
    }

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'تم تحديث تفاصيل طلب التسعير بنجاح'
                : 'تم إنشاء طلب التسعير وتوزيعه على الموردين بنجاح',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      final err = ref.read(rfqProvider).mutationError;
      final presented = ErrorPresenter.present(
        err ?? Exception('حدث خطأ أثناء حفظ طلب التسعير'),
        isArabic: true,
      );
      setState(() {
        _submitting = false;
        _validationError = presented.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MaterialsDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: MaterialsDarkTokens.surface,
        foregroundColor: MaterialsDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          _isEditMode ? 'تعديل طلب التسعير' : 'إنشاء طلب تسعير جديد',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: Column(
        children: [
          _buildStepHeader(),
          if (_validationError != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _validationError!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: switch (_currentStep) {
                0 => _buildStepOneProjectAndBoq(),
                1 => _buildStepTwoLocationAndSchedule(),
                _ => _buildStepThreeReviewAndDispatch(),
              },
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildStepHeader() {
    const steps = [
      (index: 0, label: 'المشروع والبنود'),
      (index: 1, label: 'الموقع والموعد'),
      (index: 2, label: 'المراجعة والتوزيع'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: MaterialsDarkTokens.surface,
        border: Border(
          bottom: BorderSide(color: MaterialsDarkTokens.border),
        ),
      ),
      child: Row(
        children: steps.map((s) {
          final isActive = _currentStep == s.index;
          final isDone = _currentStep > s.index;
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive || isDone
                        ? MaterialsDarkTokens.amber
                        : MaterialsDarkTokens.canvas,
                    border: Border.all(
                      color: isActive || isDone
                          ? MaterialsDarkTokens.amber
                          : MaterialsDarkTokens.border,
                    ),
                  ),
                  child: isDone
                      ? const Icon(Icons.check, size: 14, color: Colors.black)
                      : Text(
                          '${s.index + 1}',
                          style: TextStyle(
                            color: isActive
                                ? Colors.black
                                : MaterialsDarkTokens.textSecondary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    s.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isActive
                          ? MaterialsDarkTokens.textPrimary
                          : MaterialsDarkTokens.textSecondary,
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStepOneProjectAndBoq() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'تفاصيل المشروع',
          style: TextStyle(
            color: MaterialsDarkTokens.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _titleController,
          style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
          decoration: _inputDecoration(
            label: 'عنوان طلب التسعير *',
            hint: 'مثال: توريد حديد وأسمنت لمشروع التجمع الخامس',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _descriptionController,
          maxLines: 3,
          style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
          decoration: _inputDecoration(
            label: 'وصف المشروع ومتطلبات التوريد *',
            hint: 'اذكر تفاصيل المشروع، شروط الجودة، وهل السعر شامل النقل والتنزيل...',
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'قائمة البنود المطلوبة (BOQ)',
              style: TextStyle(
                color: MaterialsDarkTokens.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                setState(() => _items.add(_EditableBoqItem()));
              },
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                color: MaterialsDarkTokens.amber,
                size: 18,
              ),
              label: const Text(
                'إضافة بند',
                style: TextStyle(
                  color: MaterialsDarkTokens.amber,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _quickMaterials.map((mat) {
            return ActionChip(
              backgroundColor: MaterialsDarkTokens.surface,
              side: const BorderSide(color: MaterialsDarkTokens.border),
              label: Text(
                '+ $mat',
                style: const TextStyle(
                  color: MaterialsDarkTokens.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () {
                setState(() {
                  if (_items.length == 1 &&
                      _items.first.nameController.text.trim().isEmpty) {
                    _items.first.nameController.text = mat;
                  } else {
                    _items.add(_EditableBoqItem(name: mat));
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        ...List.generate(_items.length, (idx) => _buildBoqItemCard(idx)),
      ],
    );
  }

  Widget _buildBoqItemCard(int index) {
    final item = _items[index];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MaterialsDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MaterialsDarkTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: MaterialsDarkTokens.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'بند #${index + 1}',
                  style: const TextStyle(
                    color: MaterialsDarkTokens.amber,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              if (_items.length > 1)
                IconButton(
                  tooltip: 'حذف البند',
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      final removed = _items.removeAt(index);
                      removed.dispose();
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: item.nameController,
            style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
            decoration: _inputDecoration(
              label: 'اسم المادة أو الخامة *',
              hint: 'مثال: حديد تسليح عز 16 مم',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: item.quantityController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
                  decoration: _inputDecoration(label: 'الكمية *', hint: '10'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<String>(
                  initialValue: item.unit,
                  dropdownColor: MaterialsDarkTokens.surface,
                  style: const TextStyle(
                    color: MaterialsDarkTokens.textPrimary,
                  ),
                  decoration: _inputDecoration(label: 'وحدة القياس'),
                  items: _units
                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => item.unit = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: item.specController,
            style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
            decoration: _inputDecoration(
              label: 'المواصفات الفنية (اختياري)',
              hint: 'مثال: طول 12 متر، درجة B500B، مطابق للمواصفات المصرية',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepTwoLocationAndSchedule() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'موقع التسليم والجدول الزمني',
          style: TextStyle(
            color: MaterialsDarkTokens.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _locationController,
          style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
          decoration: _inputDecoration(
            label: 'عنوان موقع التوريد / المشروع *',
            hint: 'مثال: القاهرة الجديدة - التجمع الخامس - الحي الثالث',
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _fetchingGps ? null : _detectGpsLocation,
          style: OutlinedButton.styleFrom(
            foregroundColor: MaterialsDarkTokens.amber,
            side: const BorderSide(color: MaterialsDarkTokens.amber),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: _fetchingGps
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: MaterialsDarkTokens.amber,
                  ),
                )
              : const Icon(Icons.my_location_rounded, size: 18),
          label: Text(
            _fetchingGps
                ? 'جاري تحديد الموقع عبر GPS...'
                : 'تحديد موقع المشروع تلقائياً (GPS)',
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'تاريخ التوريد المطلوب (اختياري)',
          style: TextStyle(
            color: MaterialsDarkTokens.textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: MaterialsDarkTokens.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MaterialsDarkTokens.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  color: MaterialsDarkTokens.amber,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _requiredByDate != null
                        ? _formatDateIso(_requiredByDate!)
                        : 'اختر تاريخ التسليم المستهدف',
                    style: TextStyle(
                      color: _requiredByDate != null
                          ? MaterialsDarkTokens.textPrimary
                          : MaterialsDarkTokens.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (_requiredByDate != null)
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _requiredByDate = null),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _notesController,
          maxLines: 3,
          style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
          decoration: _inputDecoration(
            label: 'ملاحظات إضافية للموردين (اختياري)',
            hint: 'أوقات دخول سيارات النقل، متطلبات الفاتورة الضريبية، طريقة السداد...',
          ),
        ),
      ],
    );
  }

  Widget _buildStepThreeReviewAndDispatch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: MaterialsDarkTokens.amber.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: MaterialsDarkTokens.amber.withValues(alpha: 0.4),
            ),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.schedule_rounded,
                color: MaterialsDarkTokens.amber,
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'سياسة التعديل: يمكنك تعديل تفاصيل طلب التسعير خلال 3 ساعات فقط من وقت إنشائه. بعد مرور 3 ساعات يتم تثبيت الطلب لضمان دقة عروض الأسعار المقدمة من الموردين.',
                  style: TextStyle(
                    color: MaterialsDarkTokens.textPrimary,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _reviewSectionCard(
          title: 'ملخص المشروع والتسليم',
          children: [
            _reviewRow('العنوان', _titleController.text.trim()),
            _reviewRow('الوصف', _descriptionController.text.trim()),
            _reviewRow('موقع التسليم', _locationController.text.trim()),
            if (_requiredByDate != null)
              _reviewRow('تاريخ التوريد', _formatDateIso(_requiredByDate!)),
            if (_notesController.text.trim().isNotEmpty)
              _reviewRow('ملاحظات إضافية', _notesController.text.trim()),
          ],
        ),
        const SizedBox(height: 12),
        _reviewSectionCard(
          title: 'البنود المطلوبة (${_items.length})',
          children: _items.asMap().entries.map((entry) {
            final idx = entry.key;
            final it = entry.value;
            final spec = it.specController.text.trim();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${idx + 1}.',
                    style: const TextStyle(
                      color: MaterialsDarkTokens.amber,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          it.nameController.text.trim(),
                          style: const TextStyle(
                            color: MaterialsDarkTokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (spec.isNotEmpty)
                          Text(
                            spec,
                            style: const TextStyle(
                              color: MaterialsDarkTokens.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    '${it.quantityController.text.trim()} ${it.unit}',
                    style: const TextStyle(
                      color: MaterialsDarkTokens.amber,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _reviewSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MaterialsDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MaterialsDarkTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: MaterialsDarkTokens.amber,
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _reviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              '$label:',
              style: const TextStyle(
                color: MaterialsDarkTokens.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: MaterialsDarkTokens.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: MaterialsDarkTokens.surface,
          border: Border(
            top: BorderSide(color: MaterialsDarkTokens.border),
          ),
        ),
        child: Row(
          children: [
            if (_currentStep > 0) ...[
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  onPressed: _submitting ? null : _previousStep,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MaterialsDarkTokens.textPrimary,
                    side: const BorderSide(color: MaterialsDarkTokens.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('السابق'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 4,
              child: FilledButton(
                onPressed: _submitting
                    ? null
                    : (_currentStep < 2 ? _nextStep : _submit),
                style: FilledButton.styleFrom(
                  backgroundColor: MaterialsDarkTokens.amber,
                  foregroundColor: Colors.black,
                  disabledBackgroundColor: MaterialsDarkTokens.amber.withValues(
                    alpha: 0.72,
                  ),
                  disabledForegroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _submitting
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isEditMode
                                ? 'جاري حفظ التعديلات...'
                                : 'جاري توزيع الطلب...',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      )
                    : Text(
                        _currentStep < 2
                            ? 'التالي'
                            : (_isEditMode
                                ? 'حفظ التعديلات'
                                : 'إرسال وتوزيع على الموردين'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({required String label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(
        color: MaterialsDarkTokens.textSecondary,
        fontSize: 13,
      ),
      hintStyle: TextStyle(
        color: MaterialsDarkTokens.textSecondary.withValues(alpha: 0.6),
        fontSize: 12.5,
      ),
      filled: true,
      fillColor: MaterialsDarkTokens.canvas,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MaterialsDarkTokens.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MaterialsDarkTokens.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: MaterialsDarkTokens.amber),
      ),
    );
  }
}
