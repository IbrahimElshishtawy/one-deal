import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/video_tours/domain/entities/video_tour_reel.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Module 2: Vertical Side Action Rail (Left Edge in RTL).
///
/// Includes:
/// - Circular creator avatar with blue verified checkmark and Amber `+` follow badge.
/// - Like button + formatted count.
/// - Comments button + count.
/// - Bookmark/Save button + count.
/// - Share button + count.
/// - Rotating audio/sound disc icon (toggles mute/unmute).
class ReelSideActionRail extends StatefulWidget {
  final VideoTourReel reel;
  final bool isMuted;
  final bool isPlaying;
  final VoidCallback onFollowTap;
  final VoidCallback onLikeTap;
  final VoidCallback onCommentsTap;
  final VoidCallback onBookmarkTap;
  final VoidCallback onShareTap;
  final VoidCallback onToggleMute;

  const ReelSideActionRail({
    super.key,
    required this.reel,
    required this.isMuted,
    required this.isPlaying,
    required this.onFollowTap,
    required this.onLikeTap,
    required this.onCommentsTap,
    required this.onBookmarkTap,
    required this.onShareTap,
    required this.onToggleMute,
  });

  @override
  State<ReelSideActionRail> createState() => _ReelSideActionRailState();
}

class _ReelSideActionRailState extends State<ReelSideActionRail>
    with SingleTickerProviderStateMixin {
  late final AnimationController _discController;

  @override
  void initState() {
    super.initState();
    _discController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    _syncDiscAnimation();
  }

  @override
  void didUpdateWidget(covariant ReelSideActionRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying ||
        oldWidget.isMuted != widget.isMuted) {
      _syncDiscAnimation();
    }
  }

  void _syncDiscAnimation() {
    if (widget.isPlaying && !widget.isMuted) {
      if (!_discController.isAnimating) {
        _discController.repeat();
      }
    } else {
      if (_discController.isAnimating) {
        _discController.stop();
      }
    }
  }

  @override
  void dispose() {
    _discController.dispose();
    super.dispose();
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  @override
  Widget build(BuildContext context) {
    final creator = widget.reel.creator;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Creator Avatar + Verified Checkmark + Amber '+' Follow Badge
        SizedBox(
          width: 52,
          height: 60,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: creator.avatarUrl != null &&
                          creator.avatarUrl!.isNotEmpty
                      ? AppNetworkImage(
                          imageUrl: creator.avatarUrl!,
                          fit: BoxFit.cover,
                          width: 46,
                          height: 46,
                        )
                      : Container(
                          color: const Color(0xFF1E293B),
                          alignment: Alignment.center,
                          child: Text(
                            creator.displayName.isNotEmpty
                                ? creator.displayName.characters.first
                                : 'د',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                        ),
                ),
              ),
              if (creator.isVerified)
                Positioned(
                  top: -2,
                  right: 0,
                  child: Container(
                    width: 17,
                    height: 17,
                    decoration: const BoxDecoration(
                      color: Color(0xFF3B82F6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 11,
                    ),
                  ),
                ),
              Positioned(
                bottom: 4,
                child: GestureDetector(
                  onTap: widget.onFollowTap,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: creator.isFollowing
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFF59E0B),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Icon(
                      creator.isFollowing
                          ? Icons.check_rounded
                          : Icons.add_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Like
        _RailActionButton(
          icon: widget.reel.isLiked
              ? Icons.favorite_rounded
              : Icons.favorite_rounded,
          iconColor: widget.reel.isLiked
              ? const Color(0xFFEF4444)
              : Colors.white,
          label: _formatCount(widget.reel.likesCount),
          onTap: widget.onLikeTap,
        ),

        const SizedBox(height: 14),

        // Comments
        _RailActionButton(
          icon: Icons.chat_bubble_rounded,
          iconColor: Colors.white,
          label: _formatCount(widget.reel.commentsCount),
          onTap: widget.onCommentsTap,
        ),

        const SizedBox(height: 14),

        // Bookmark / Save
        _RailActionButton(
          icon: widget.reel.isBookmarked
              ? Icons.bookmark_rounded
              : Icons.bookmark_rounded,
          iconColor: widget.reel.isBookmarked
              ? const Color(0xFFF59E0B)
              : Colors.white,
          label: _formatCount(widget.reel.bookmarksCount),
          onTap: widget.onBookmarkTap,
        ),

        const SizedBox(height: 14),

        // Share
        _RailActionButton(
          icon: Icons.reply_rounded,
          iconColor: Colors.white,
          label: _formatCount(widget.reel.sharesCount),
          flipIcon: true,
          onTap: widget.onShareTap,
        ),

        const SizedBox(height: 16),

        // Rotating Audio / Mute Disc
        GestureDetector(
          onTap: widget.onToggleMute,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _discController,
                  builder: (_, child) {
                    return Transform.rotate(
                      angle: _discController.value * 2 * math.pi,
                      child: child,
                    );
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const SweepGradient(
                        colors: [
                          Color(0xFF1F242B),
                          Color(0xFF3A414C),
                          Color(0xFF1A1D21),
                          Color(0xFF3A414C),
                          Color(0xFF1F242B),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                        width: 1.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.isMuted
                            ? Colors.white54
                            : const Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.isMuted
                          ? Icons.volume_off_rounded
                          : Icons.music_note_rounded,
                      color: Colors.white,
                      size: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RailActionButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final bool flipIcon;
  final VoidCallback onTap;

  const _RailActionButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
    this.flipIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget iconWidget = Icon(
      icon,
      color: iconColor,
      size: 30,
      shadows: const [
        Shadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 2)),
      ],
    );
    if (flipIcon) {
      iconWidget = Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(-1, 1, 1),
        child: iconWidget,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          iconWidget,
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              shadows: [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 6,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
