import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Module 4: Request for Quotation (RFQ) Quick Action Banner.
///
/// Dark-amber tinted card with:
/// - Start (Right in RTL): Title `عندك مقايسة أو قائمة خامات؟` + subtitle
/// - End (Left in RTL): Solid Amber CTA button `اطلب عرض سعر` with document icon
class RfqQuickActionBanner extends StatelessWidget {
  final VoidCallback onRequestQuoteTap;

  const RfqQuickActionBanner({
    super.key,
    required this.onRequestQuoteTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: [
              Color(0xFF1F1B14),
              MaterialsDarkTokens.amberTintBg,
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: MaterialsDarkTokens.amberBorder),
        ),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'عندك مقايسة أو قائمة خامات؟',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: MaterialsDarkTokens.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'اطلب عروض أسعار من أقرب الموردين للموقع ووفر في التكلفة',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: MaterialsDarkTokens.textSecondary,
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Material(
              color: MaterialsDarkTokens.amber,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: onRequestQuoteTap,
                borderRadius: BorderRadius.circular(10),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        color: Color(0xFF111317),
                        size: 16,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'اطلب عرض سعر',
                        style: TextStyle(
                          color: Color(0xFF111317),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
