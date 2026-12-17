import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/theme/buyer_journey_theme.dart';

/// Bottom sheet for updating a saved listing's interest status across all 6 stages.
Future<BuyerInterestStatus?> showBuyerInterestStatusSheet(
  BuildContext context, {
  required BuyerSavedListing listing,
}) {
  final isArabic = Directionality.of(context) == TextDirection.rtl;
  return showModalBottomSheet<BuyerInterestStatus>(
    context: context,
    backgroundColor: BuyerJourneyTheme.surface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetCtx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: BuyerJourneyTheme.border(sheetCtx),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isArabic ? 'تحديث حالة الاهتمام' : 'Update Interest Status',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: BuyerJourneyTheme.textPrimary(sheetCtx),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                listing.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  color: BuyerJourneyTheme.textMuted(sheetCtx),
                ),
              ),
              const SizedBox(height: 14),
              ...BuyerInterestStatus.values.map((status) {
                final selected = listing.interestStatus == status;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    key: Key('interest_status_option_${status.id}'),
                    onTap: () => Navigator.of(sheetCtx).pop(status),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? status.color.withValues(alpha: 0.14)
                            : BuyerJourneyTheme.surfaceElevated(sheetCtx),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? status.color
                              : BuyerJourneyTheme.border(sheetCtx),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: status.color.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              status.icon,
                              size: 18,
                              color: status.color,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              status.label(isArabic: isArabic),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: BuyerJourneyTheme.textPrimary(sheetCtx),
                              ),
                            ),
                          ),
                          if (selected)
                            Icon(
                              Icons.check_circle_rounded,
                              color: status.color,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}

/// Bottom sheet for editing a buyer's private note on a saved listing.
Future<String?> showBuyerNoteEditorSheet(
  BuildContext context, {
  required BuyerSavedListing listing,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: BuyerJourneyTheme.surface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetCtx) => _BuyerNoteEditorBody(listing: listing),
  );
}

class _BuyerNoteEditorBody extends StatefulWidget {
  final BuyerSavedListing listing;

  const _BuyerNoteEditorBody({required this.listing});

  @override
  State<_BuyerNoteEditorBody> createState() => _BuyerNoteEditorBodyState();
}

class _BuyerNoteEditorBodyState extends State<_BuyerNoteEditorBody> {
  late final TextEditingController _controller;

  static const _quickTagsAr = [
    'مطلوب معاينة ميدانية',
    'السعر قابل للتفاوض',
    'تواصل مع البائع مرة أخرى',
    'مقارنة مع بديل آخر',
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.listing.privateNote);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _appendTag(String tag) {
    final current = _controller.text.trim();
    _controller.text = current.isEmpty ? tag : '$current — $tag';
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: BuyerJourneyTheme.border(context),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: BuyerJourneyTheme.copperWarm,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isArabic ? 'ملاحظات المشتري الخاصة' : 'Private Buyer Notes',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: BuyerJourneyTheme.textPrimary(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              isArabic
                  ? 'هذه الملاحظة خاصة بك وحدك ولا تظهر للبائع أو لأي مستخدم آخر.'
                  : 'Private to you only — never visible to sellers.',
              style: TextStyle(
                fontSize: 12,
                color: BuyerJourneyTheme.textMuted(context),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('buyer_private_note_field'),
              controller: _controller,
              maxLines: 4,
              style: TextStyle(
                color: BuyerJourneyTheme.textPrimary(context),
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: isArabic
                    ? 'اكتب ملاحظات المعاينة، السعر المستهدف، أو الأسئلة للبائع...'
                    : 'Write inspection notes, target price, or questions...',
                hintStyle: TextStyle(
                  color: BuyerJourneyTheme.textMuted(context),
                  fontSize: 13,
                ),
                filled: true,
                fillColor: BuyerJourneyTheme.surfaceElevated(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: BuyerJourneyTheme.border(context),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: BuyerJourneyTheme.border(context),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickTagsAr
                  .map(
                    (tag) => ActionChip(
                      label: Text(
                        tag,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: BuyerJourneyTheme.textSecondary(context),
                        ),
                      ),
                      backgroundColor:
                          BuyerJourneyTheme.surfaceElevated(context),
                      side: BorderSide(
                        color: BuyerJourneyTheme.border(context),
                      ),
                      onPressed: () => _appendTag(tag),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (_controller.text.isNotEmpty)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(''),
                    child: Text(
                      isArabic ? 'مسح' : 'Clear',
                      style: const TextStyle(color: Color(0xFFEF4444)),
                    ),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(isArabic ? 'إلغاء' : 'Cancel'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('buyer_save_note_button'),
                  onPressed: () => Navigator.of(context).pop(_controller.text),
                  style: FilledButton.styleFrom(
                    backgroundColor: BuyerJourneyTheme.navyPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(isArabic ? 'حفظ الملاحظة' : 'Save Note'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet to assign a listing to one or more buyer collections.
Future<void> showBuyerCollectionAssignSheet(
  BuildContext context, {
  required BuyerSavedListing listing,
  required List<BuyerCollection> collections,
  required void Function(String collectionId) onToggleCollection,
}) {
  final isArabic = Directionality.of(context) == TextDirection.rtl;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: BuyerJourneyTheme.surface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (sheetCtx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final currentIds = [...listing.collectionIds];
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: BuyerJourneyTheme.border(ctx),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isArabic ? 'إضافة إلى مجموعة' : 'Assign to Collection',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: BuyerJourneyTheme.textPrimary(ctx),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...collections.map((col) {
                    final included = currentIds.contains(col.id);
                    return CheckboxListTile(
                      value: included,
                      activeColor: col.accentColor,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        col.title(isArabic: isArabic),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: BuyerJourneyTheme.textPrimary(ctx),
                        ),
                      ),
                      subtitle: Text(
                        col.descriptionAr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: BuyerJourneyTheme.textMuted(ctx),
                        ),
                      ),
                      onChanged: (_) {
                        onToggleCollection(col.id);
                        Navigator.of(ctx).pop();
                      },
                    );
                  }),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Dialog to create a new custom buyer collection.
Future<({String name, String description})?> showCreateCollectionDialog(
  BuildContext context,
) {
  final nameCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final isArabic = Directionality.of(context) == TextDirection.rtl;
  return showDialog<({String name, String description})>(
    context: context,
    builder: (dialogCtx) {
      return AlertDialog(
        backgroundColor: BuyerJourneyTheme.surface(dialogCtx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          isArabic ? 'إنشاء مجموعة جديدة' : 'Create Collection',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: BuyerJourneyTheme.textPrimary(dialogCtx),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: TextStyle(color: BuyerJourneyTheme.textPrimary(dialogCtx)),
              decoration: InputDecoration(
                labelText: isArabic ? 'اسم المجموعة' : 'Collection Name',
                hintText: isArabic ? 'مثال: شقق الساحل الشمالي' : 'e.g. North Coast Villas',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              style: TextStyle(color: BuyerJourneyTheme.textPrimary(dialogCtx)),
              decoration: InputDecoration(
                labelText: isArabic ? 'وصف مختصر (اختياري)' : 'Short description',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.of(dialogCtx).pop((
                name: nameCtrl.text.trim(),
                description: descCtrl.text.trim(),
              ));
            },
            style: FilledButton.styleFrom(
              backgroundColor: BuyerJourneyTheme.navyPrimary,
              foregroundColor: Colors.white,
            ),
            child: Text(isArabic ? 'إنشاء' : 'Create'),
          ),
        ],
      );
    },
  );
}
