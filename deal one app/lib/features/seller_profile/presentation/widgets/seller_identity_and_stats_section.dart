import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/seller_profile/domain/entities/seller_profile.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Module 2: Seller Identity, 3-Column Stats Bar, and Buyer/Owner Action Buttons.
class SellerIdentityAndStatsSection extends StatelessWidget {
  final SellerProfile profile;
  final bool isOwnerMode;
  final VoidCallback onChatTap;
  final VoidCallback onCallTap;
  final VoidCallback onFollowTap;
  final VoidCallback onEditProfileTap;
  final VoidCallback onSellerCenterTap;

  const SellerIdentityAndStatsSection({
    super.key,
    required this.profile,
    required this.isOwnerMode,
    required this.onChatTap,
    required this.onCallTap,
    required this.onFollowTap,
    required this.onEditProfileTap,
    required this.onSellerCenterTap,
  });

  static const Color _surface = Color(0xFF1A1D21);
  static const Color _border = Color(0xFF2A2F36);
  static const Color _amber = Color(0xFFF59E0B);

  String _formatFollowers(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Identity Row (RTL: Right = Avatar + Verified, Left = Name + Subtitle + Online)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 74,
                height: 74,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF1A1D21),
                        border: Border.all(
                          color: const Color(0xFF2A2F36),
                          width: 2.5,
                        ),
                      ),
                      child: ClipOval(
                        child: profile.avatarUrl != null &&
                                profile.avatarUrl!.isNotEmpty
                            ? AppNetworkImage(
                                imageUrl: profile.avatarUrl!,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                color: const Color(0xFF252A34),
                                alignment: Alignment.center,
                                child: Text(
                                  profile.name.isNotEmpty
                                      ? profile.name.characters.first
                                      : 'م',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    if (profile.isVerified)
                      Positioned(
                        bottom: 2,
                        left: 0,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF0F1115),
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${profile.accountTypeLabel} • ',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.location_on_outlined,
                          color: Color(0xFF94A3B8),
                          size: 14,
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            profile.locationText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: profile.isOnline
                                ? const Color(0xFF22C55E)
                                : const Color(0xFF64748B),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${profile.isOnline ? 'متصل الآن' : 'غير متصل حالياً'} • ${profile.responseTimeText}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: profile.isOnline
                                  ? const Color(0xFF4ADE80)
                                  : const Color(0xFF94A3B8),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Compact 3-Column Stats Bar
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border, width: 1),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: _amber,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              profile.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${profile.reviewsCount} تقييم',
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: _border,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${profile.activeListingsCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'إعلان نشط',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: _border,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _formatFollowers(profile.followersCount),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'متابع',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Primary Action Buttons Row (Owner Mode vs Buyer Mode)
          if (isOwnerMode)
            Row(
              children: [
                Expanded(
                  child: _ProfileActionButton(
                    label: 'تعديل البروفايل',
                    icon: Icons.edit_outlined,
                    backgroundColor: _amber,
                    foregroundColor: const Color(0xFF111827),
                    onTap: onEditProfileTap,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ProfileActionButton(
                    label: 'مركز البائع',
                    icon: Icons.storefront_outlined,
                    backgroundColor: _surface,
                    foregroundColor: Colors.white,
                    borderColor: _border,
                    onTap: onSellerCenterTap,
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: _ProfileActionButton(
                    label: 'محادثة',
                    icon: Icons.chat_bubble_outline_rounded,
                    backgroundColor: _amber,
                    foregroundColor: const Color(0xFF111827),
                    onTap: onChatTap,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ProfileActionButton(
                    label: 'اتصال',
                    icon: Icons.phone_outlined,
                    backgroundColor: const Color(0xFF1E293B),
                    foregroundColor: const Color(0xFF60A5FA),
                    borderColor: const Color(0xFF334155),
                    onTap: onCallTap,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ProfileActionButton(
                    label: profile.isFollowing ? 'متابع' : 'متابعة',
                    icon: profile.isFollowing
                        ? Icons.check_rounded
                        : Icons.person_add_alt_1_outlined,
                    backgroundColor: profile.isFollowing
                        ? _amber.withValues(alpha: 0.14)
                        : _surface,
                    foregroundColor: profile.isFollowing ? _amber : Colors.white,
                    borderColor: profile.isFollowing ? _amber : _border,
                    onTap: onFollowTap,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ProfileActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final VoidCallback onTap;

  const _ProfileActionButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 1)
                : null,
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: foregroundColor),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: foregroundColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
