import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';

/// Independent Trust & Seller Verification highlight widget for Home Screen.
class HomeTrustVerificationWidget extends StatelessWidget {
  final HomeWidgetConfigModel config;
  final bool isArabic;
  final VoidCallback onActionTap;

  const HomeTrustVerificationWidget({
    super.key,
    required this.config,
    required this.isArabic,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final hPad = context.horizontalScreenPadding;
    final isCompact = config.layout == 'compact';

    return Padding(
      key: const Key('home_trust_verification_widget'),
      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 6),
      child: InkWell(
        onTap: onActionTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: EdgeInsets.all(isCompact ? 14 : 18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F2A56), Color(0xFF1D4ED8)],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      config.title(isArabic: isArabic),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      config.subtitle(isArabic: isArabic) ??
                          (isArabic
                              ? 'وثّق حسابك كبائع معتمد لزيادة ثقة المشترين ومضاعفة مبيعاتك.'
                              : 'Verify your seller account to build buyer trust and grow faster.'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white.withValues(alpha: 0.88),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
