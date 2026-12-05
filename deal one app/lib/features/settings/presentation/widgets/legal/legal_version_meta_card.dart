import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';

/// Displays legal document title, version, last updated timestamp, and publication status.
class LegalVersionMetaCard extends StatelessWidget {
  final LegalDocumentEntity doc;

  const LegalVersionMetaCard({super.key, required this.doc});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final title = isArabic ? doc.titleAr : doc.titleEn;
    final updated = doc.updatedAt != null
        ? DateFormat('yyyy-MM-dd').format(doc.updatedAt!.toLocal())
        : null;
    final badgeColor = doc.isOfficialContent
        ? DealOneTokens.successGreen
        : DealOneTokens.amber;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: DealOneTokens.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: DealOneTokens.navy.withValues(alpha: 0.1),
                  borderRadius: AppRadii.md,
                ),
                child: Icon(
                  doc.type == 'privacy'
                      ? Icons.privacy_tip_outlined
                      : Icons.description_outlined,
                  color: DealOneTokens.primaryAccentOf(context),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetaChip(
                icon: doc.isOfficialContent
                    ? Icons.verified_rounded
                    : Icons.pending_actions_rounded,
                label: doc.isOfficialContent
                    ? (isArabic
                          ? 'نسخة رسمية معتمدة'
                          : 'Official Published Policy')
                    : (isArabic
                          ? 'بانتظار الاعتماد القانوني'
                          : 'Pending Legal Approval'),
                color: badgeColor,
              ),
              _MetaChip(
                icon: Icons.tag_rounded,
                label: isArabic
                    ? 'الإصدار: ${doc.version}'
                    : 'Version: ${doc.version}',
                color: DealOneTokens.primaryAccentOf(context),
              ),
              if (updated != null)
                _MetaChip(
                  icon: Icons.update_rounded,
                  label: isArabic
                      ? 'آخر تحديث: $updated'
                      : 'Last updated: $updated',
                  color: DealOneTokens.textSecondaryOf(context),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: AppRadii.full,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
