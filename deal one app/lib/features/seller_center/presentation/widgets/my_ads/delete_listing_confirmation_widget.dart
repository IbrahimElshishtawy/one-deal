import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';

/// Confirmation dialog for soft-deleting a seller listing while preserving chat & booking history.
class DeleteListingConfirmationWidget extends StatelessWidget {
  final String listingTitle;

  const DeleteListingConfirmationWidget({
    super.key,
    required this.listingTitle,
  });

  static Future<bool> show(
    BuildContext context, {
    required String listingTitle,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) =>
          DeleteListingConfirmationWidget(listingTitle: listingTitle),
    );
    return confirmed == true;
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(
            Icons.delete_outline_rounded,
            color: DealOneTokens.dangerRed,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isArabic ? 'حذف المنشور' : 'Delete Listing',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isArabic
                ? 'هل أنت متأكد من حذف "$listingTitle"؟'
                : 'Are you sure you want to delete "$listingTitle"?',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            isArabic
                ? 'سيتم إخفاء المنشور وأرشفته نهائياً من قائمة منشوراتك، مع الحفاظ على سجل المحادثات والحجوزات السابقة.'
                : 'This listing will be archived and removed from your active listings. Existing conversations and booking history will be preserved.',
            style: TextStyle(
              fontSize: 12.5,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(isArabic ? 'إلغاء' : 'Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: DealOneTokens.dangerRed,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(isArabic ? 'تأكيد الحذف' : 'Delete'),
        ),
      ],
    );
  }
}
