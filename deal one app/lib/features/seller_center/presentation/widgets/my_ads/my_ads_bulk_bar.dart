import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';

/// Bottom action bar displayed during Bulk Selection mode for safe
/// multi-ad archiving and draft deletion.
class MyAdsBulkBar extends StatelessWidget {
  final int selectedCount;
  final int archivableCount;
  final int draftCount;
  final bool isRunning;
  final VoidCallback onArchiveSelected;
  final VoidCallback onDeleteDrafts;
  final VoidCallback onCancel;

  const MyAdsBulkBar({
    super.key,
    required this.selectedCount,
    required this.archivableCount,
    required this.draftCount,
    required this.isRunning,
    required this.onArchiveSelected,
    required this.onDeleteDrafts,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Container(
      key: const Key('my_ads_bulk_bar'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        border: Border(
          top: BorderSide(color: DealOneTokens.cardBorderOf(context)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Text(
              isArabic ? 'محدد: $selectedCount' : 'Selected: $selectedCount',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const Spacer(),
            if (isRunning)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else ...[
              if (archivableCount > 0)
                OutlinedButton.icon(
                  key: const Key('my_ads_bulk_archive_button'),
                  onPressed: onArchiveSelected,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadii.md,
                    ),
                  ),
                  icon: const Icon(Icons.archive_outlined, size: 16),
                  label: Text(
                    isArabic
                        ? 'أرشفة ($archivableCount)'
                        : 'Archive ($archivableCount)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (draftCount > 0) ...[
                const SizedBox(width: 8),
                FilledButton.icon(
                  key: const Key('my_ads_bulk_delete_drafts_button'),
                  onPressed: onDeleteDrafts,
                  style: FilledButton.styleFrom(
                    backgroundColor: DealOneTokens.dangerRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadii.md,
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: Text(
                    isArabic
                        ? 'حذف المسودات ($draftCount)'
                        : 'Delete Drafts ($draftCount)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              IconButton(
                onPressed: onCancel,
                icon: const Icon(Icons.close_rounded, size: 18),
                tooltip: isArabic ? 'إغلاق' : 'Close',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
