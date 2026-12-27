import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';
import 'package:market_space/features/main_hub/presentation/theme/main_home_dark_tokens.dart';

/// Module 4: "تداول بأمان مع بائعين موثقين" Seller Verification Banner.
///
/// Sleek dark navy-to-blue gradient glass card with verified shield icon,
/// bold title, concise subtitle, and trailing chevron.
class SellerVerificationBanner extends StatelessWidget {
  final VerificationBannerConfig config;
  final VoidCallback onTap;

  const SellerVerificationBanner({
    super.key,
    required this.config,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (!config.visible) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  MainHomeDarkTokens.verifyNavyStart,
                  MainHomeDarkTokens.verifyNavyEnd,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: MainHomeDarkTokens.verifyBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: MainHomeDarkTokens.verifyIconBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0x4D60A5FA),
                    ),
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        config.titleAr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        config.subtitleAr,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: MainHomeDarkTokens.textSecondary,
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: MainHomeDarkTokens.textSecondary,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
