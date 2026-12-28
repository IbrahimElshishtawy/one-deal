import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';
import 'package:market_space/features/real_estate/requests/presentation/providers/property_requests_providers.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Dark Mode Bottom Sheet to Create or Edit a Custom Property Search Request.
class CustomPropertyRequestFormSheet extends StatefulWidget {
  final PropertyRequest? existing;

  const CustomPropertyRequestFormSheet({super.key, this.existing});

  @override
  State<CustomPropertyRequestFormSheet> createState() =>
      _CustomPropertyRequestFormSheetState();
}

class _CustomPropertyRequestFormSheetState
    extends State<CustomPropertyRequestFormSheet> {
  static const Color _amber = Color(0xFFF59E0B);
  static const List<String> _propertyTypes = [
    'شقة',
    'فيلا مستقلة',
    'تاون هاوس',
    'دوبلكس',
    'مكتب إداري',
    'أرض',
  ];
  static const List<String> _finishingLevels = [
    'سوبر لوكس',
    'ألترا سوبر لوكس',
    'نصف تشطيب',
    'على الطوب',
  ];
  static const List<String> _paymentOptions = ['تقسيط', 'كاش', 'كاش أو تقسيط'];
  static const List<String> _purposeOptions = ['شراء', 'إيجار'];
  static const List<String> _popularAreas = [
    'التجمع الخامس',
    'الشيخ زايد',
    '6 أكتوبر',
    'العاصمة الإدارية',
    'المعادي',
    'مدينة نصر',
    'الساحل الشمالي',
    'العين السخنة',
    'الشروق',
    'العبور',
  ];

  late String _propertyType;
  late String _finishing;
  late String _paymentPreference;
  String _purpose = 'شراء';
  int _bedrooms = 3;
  int _bathrooms = 2;

  late final TextEditingController _areaController;
  late final TextEditingController _minAreaSqmController;
  late final TextEditingController _maxAreaSqmController;
  late final TextEditingController _minBudgetController;
  late final TextEditingController _maxBudgetController;
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _propertyType = e?.propertyType ?? _propertyTypes.first;
    _finishing = e?.finishingLevel ?? _finishingLevels.first;
    _paymentPreference = e?.paymentPreference ?? _paymentOptions.first;
    _bedrooms = e?.bedrooms ?? 3;
    _areaController = TextEditingController(
      text: e?.targetArea ?? 'التجمع الخامس',
    );
    _minAreaSqmController = TextEditingController();
    _maxAreaSqmController = TextEditingController();
    _minBudgetController = TextEditingController(
      text: e?.budgetMin != null ? e!.budgetMin!.round().toString() : '',
    );
    _maxBudgetController = TextEditingController(
      text: e?.budgetMax != null ? e!.budgetMax!.round().toString() : '',
    );
    _notesController = TextEditingController(text: e?.notes ?? '');
  }

  @override
  void dispose() {
    _areaController.dispose();
    _minAreaSqmController.dispose();
    _maxAreaSqmController.dispose();
    _minBudgetController.dispose();
    _maxBudgetController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    final area = _areaController.text.trim();
    if (area.isEmpty) return;
    final minB = double.tryParse(_minBudgetController.text.trim());
    final maxB = double.tryParse(_maxBudgetController.text.trim());
    final minSqm = _minAreaSqmController.text.trim();
    final maxSqm = _maxAreaSqmController.text.trim();
    final extraDetails = <String>[
      'الغرض: $_purpose',
      'الحمامات: $_bathrooms',
      if (minSqm.isNotEmpty || maxSqm.isNotEmpty)
        'المساحة: ${minSqm.isNotEmpty ? minSqm : '-'} إلى ${maxSqm.isNotEmpty ? maxSqm : '-'} م²',
      if (_notesController.text.trim().isNotEmpty) _notesController.text.trim(),
    ].join(' • ');

    if (widget.existing != null) {
      Navigator.of(context).pop(
        UpdateCustomSearchRequestParams(
          requestId: widget.existing!.id,
          propertyType: _propertyType,
          targetArea: area,
          budgetMin: minB,
          budgetMax: maxB,
          bedrooms: _bedrooms,
          finishingLevel: _finishing,
          paymentPreference: _paymentPreference,
          notes: extraDetails,
        ),
      );
    } else {
      Navigator.of(context).pop(
        CreateCustomSearchRequestParams(
          propertyType: _propertyType,
          targetArea: area,
          budgetMin: minB,
          budgetMax: maxB,
          bedrooms: _bedrooms,
          finishingLevel: _finishing,
          paymentPreference: _paymentPreference,
          notes: extraDetails,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEditing = widget.existing != null;

    return Container(
      padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + bottomInset),
      decoration: const BoxDecoration(
        color: Color(0xFF14171C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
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
            Text(
              isEditing ? 'تعديل طلب البحث الخاص' : 'إنشاء طلب بحث عقاري خاص',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'الغرض',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _purposeOptions.map((p) {
                final selected = p == _purpose;
                return ChoiceChip(
                  label: Text(p),
                  selected: selected,
                  selectedColor: _amber,
                  backgroundColor: const Color(0xFF1D222B),
                  labelStyle: TextStyle(
                    color: selected ? Colors.black : Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _purpose = p),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            const Text(
              'المنطقة / المكان المطلوب',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _popularAreas.map((loc) {
                final selected = _areaController.text.trim() == loc;
                return ChoiceChip(
                  label: Text(loc, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  selectedColor: _amber,
                  backgroundColor: const Color(0xFF1D222B),
                  labelStyle: TextStyle(
                    color: selected ? Colors.black : Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _areaController.text = loc),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minAreaSqmController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: 'أقل مساحة (م²)',
                      labelStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: const Color(0xFF1D222B),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _maxAreaSqmController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      labelText: 'أقصى مساحة (م²)',
                      labelStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: const Color(0xFF1D222B),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'عدد الحمامات',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Wrap(
                  spacing: 6,
                  children: [1, 2, 3, 4].map((b) {
                    final selected = _bathrooms == b;
                    return ChoiceChip(
                      label: Text('$b'),
                      selected: selected,
                      selectedColor: _amber,
                      backgroundColor: const Color(0xFF1D222B),
                      labelStyle: TextStyle(
                        color: selected ? Colors.black : Colors.white70,
                      ),
                      onSelected: (_) => setState(() => _bathrooms = b),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'نوع العقار',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _propertyTypes.map((t) {
                final selected = t == _propertyType;
                return ChoiceChip(
                  label: Text(t),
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
                  onSelected: (_) => setState(() => _propertyType = t),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _areaController,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('المنطقة أو المدينة المستهدفة'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minBudgetController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration('الحد الأدنى (ج.م)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _maxBudgetController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration('الحد الأقصى (ج.م)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'التشطيب',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _finishingLevels.map((f) {
                final selected = f == _finishing;
                return ChoiceChip(
                  label: Text(f),
                  selected: selected,
                  selectedColor: _amber,
                  backgroundColor: const Color(0xFF1A1D21),
                  side: BorderSide(
                    color: selected ? _amber : const Color(0xFF2A2F36),
                  ),
                  labelStyle: TextStyle(
                    color: selected ? const Color(0xFF111827) : Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _finishing = f),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            const Text(
              'طريقة السداد',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _paymentOptions.map((p) {
                final selected = p == _paymentPreference;
                return ChoiceChip(
                  label: Text(p),
                  selected: selected,
                  selectedColor: _amber,
                  backgroundColor: const Color(0xFF1A1D21),
                  side: BorderSide(
                    color: selected ? _amber : const Color(0xFF2A2F36),
                  ),
                  labelStyle: TextStyle(
                    color: selected ? const Color(0xFF111827) : Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _paymentPreference = p),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              style: const TextStyle(color: Colors.white),
              maxLines: 2,
              decoration: _inputDecoration('ملاحظات إضافية (اختياري)...'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _amber,
                  foregroundColor: const Color(0xFF111827),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isEditing ? 'حفظ التعديلات' : 'إرسال الطلب',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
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

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
      filled: true,
      fillColor: const Color(0xFF1A1D21),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2A2F36)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2A2F36)),
      ),
    );
  }
}

/// Dark Mode Bottom Sheet showing Matched Offers for a Custom Search Request.
class MatchedOffersBottomSheet extends ConsumerWidget {
  final PropertyRequest request;
  final ValueChanged<String> onOpenListing;

  const MatchedOffersBottomSheet({
    super.key,
    required this.request,
    required this.onOpenListing,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offersAsync = ref.watch(matchedOffersProvider(request.id));

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF14171C),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'العروض المطابقة (${request.matchedOffersCount})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Colors.white12),
              Expanded(
                child: offersAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                  error: (_, _) => const Center(
                    child: Text(
                      'تعذر تحميل العروض المطابقة',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                  data: (offers) {
                    if (offers.isEmpty) {
                      return const Center(
                        child: Text(
                          'سيتم إشعارك فور وصول عروض جديدة مطابقة لطلبك.',
                          style: TextStyle(color: Colors.white60, fontSize: 14),
                        ),
                      );
                    }
                    return ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: offers.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final offer = offers[index];
                        final priceStr =
                            '${NumberFormat('#,##0', 'en_US').format(offer.price.round())} ج.م';
                        return InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                            onOpenListing(offer.listingId);
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1D21),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFF2A2F36),
                              ),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: offer.thumbnailUrl != null &&
                                          offer.thumbnailUrl!.isNotEmpty
                                      ? AppNetworkImage(
                                          imageUrl: offer.thumbnailUrl!,
                                          width: 68,
                                          height: 68,
                                          fit: BoxFit.cover,
                                        )
                                      : Container(
                                          width: 68,
                                          height: 68,
                                          color: const Color(0xFF252A34),
                                          child: const Icon(
                                            Icons.apartment_rounded,
                                            color: Colors.white54,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        offer.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        offer.locationText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        priceStr,
                                        style: const TextStyle(
                                          color: Color(0xFFF59E0B),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Dark Mode Bottom Sheet showing Installment / Purchase Quote Details.
class QuoteDetailsBottomSheet extends StatelessWidget {
  final PropertyRequest request;
  final VoidCallback onChatTap;
  final VoidCallback? onOpenListingTap;

  const QuoteDetailsBottomSheet({
    super.key,
    required this.request,
    required this.onChatTap,
    this.onOpenListingTap,
  });

  @override
  Widget build(BuildContext context) {
    final price = request.price ?? 0;
    final downPct = request.downPaymentPercent ?? 20;
    final years = request.installmentYears ?? 7;
    final downAmount = price * (downPct / 100);
    final remaining = (price - downAmount).clamp(0, double.infinity);
    final monthly = years > 0 ? remaining / (years * 12) : 0.0;
    final fmt = NumberFormat('#,##0', 'en_US');

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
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
          Text(
            request.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            request.agencyName ?? 'شريك عقاري معتمد',
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          ),
          const SizedBox(height: 16),
          _detailRow('إجمالي السعر', '${fmt.format(price.round())} ج.م'),
          _detailRow(
            'المقدم (${downPct.round()}%)',
            '${fmt.format(downAmount.round())} ج.م',
          ),
          _detailRow('مدة التقسيط', '$years سنوات'),
          _detailRow(
            'القسط الشهري التقديري',
            '${fmt.format(monthly.round())} ج.م',
            highlight: true,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (onOpenListingTap != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onOpenListingTap!();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF2A2F36)),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('عرض العقار'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onChatTap();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: const Color(0xFF111827),
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: const Text(
                    'تواصل مع الوكيل',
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

  Widget _detailRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: highlight ? const Color(0xFFF59E0B) : Colors.white,
              fontSize: highlight ? 15 : 13.5,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
