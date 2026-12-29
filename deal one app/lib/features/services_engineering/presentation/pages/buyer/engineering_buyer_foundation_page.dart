import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Clean, non-mocked foundational page for Engineering Services Buyer
/// modules scheduled for full backend + workflow integration in Phases 2–7.
///
/// Preserves Engineering Services section context, Premium Dark Material 3
/// visual system, RTL layout, and [ServicesDrawer] navigation.
class EngineeringBuyerFoundationPage extends StatelessWidget {
  final String routeKey;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final IconData icon;
  final String? projectId;

  const EngineeringBuyerFoundationPage({
    super.key,
    required this.routeKey,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.icon,
    this.projectId,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final title = isArabic ? titleAr : titleEn;
    final subtitle = isArabic ? subtitleAr : subtitleEn;

    return Scaffold(
      key: Key('engineering_buyer_page_$routeKey'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: ServicesDarkTokens.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: ServicesDarkTokens.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: ServicesDarkTokens.amber.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: ServicesDarkTokens.amber.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Icon(
                        icon,
                        size: 30,
                        color: ServicesDarkTokens.amber,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: ServicesDarkTokens.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: ServicesDarkTokens.textSecondary,
                        fontSize: 13.5,
                        height: 1.5,
                      ),
                    ),
                    if (projectId != null && projectId!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: ServicesDarkTokens.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: ServicesDarkTokens.border),
                        ),
                        child: Text(
                          isArabic
                              ? 'المشروع المرتبط: $projectId'
                              : 'Linked Project: $projectId',
                          style: const TextStyle(
                            color: ServicesDarkTokens.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
