import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/real_estate/domain/entities/reel_item_entity.dart';

/// Full-screen Reels overlay UI for Real Estate video tours:
/// - Top segmented progress bar + optional close/mute/play controls.
/// - Bottom-start (right in RTL): operation badge, price, area, region, title, seller.
/// - End vertical action rail (left in RTL): Quick Details, Book Inspection, Chat, Favorite, Share.
/// - Bottom CTA row: Full Property Details + Call Seller.
class ReelOverlayControls extends StatelessWidget {
  final ReelItemEntity item;
  final int totalSegments;
  final int activeIndex;
  final double progress;
  final bool isPlaying;
  final bool isMuted;
  final bool isFavorite;
  final bool showCloseButton;
  final double extraTopPadding;
  final VoidCallback onClose;
  final VoidCallback onToggleMute;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleFavorite;
  final VoidCallback onShare;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenMap;
  final VoidCallback onCallSeller;
  final VoidCallback onOpenDetails;
  final VoidCallback? onQuickDetails;
  final VoidCallback? onBookInspection;

  const ReelOverlayControls({
    super.key,
    required this.item,
    required this.totalSegments,
    required this.activeIndex,
    required this.progress,
    required this.isPlaying,
    required this.isMuted,
    required this.isFavorite,
    this.showCloseButton = true,
    this.extraTopPadding = 0,
    required this.onClose,
    required this.onToggleMute,
    required this.onTogglePlay,
    required this.onToggleFavorite,
    required this.onShare,
    required this.onOpenChat,
    required this.onOpenMap,
    required this.onCallSeller,
    required this.onOpenDetails,
    this.onQuickDetails,
    this.onBookInspection,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final rooms = item.attributes['rooms'];
    final baths = item.attributes['baths'];
    final areaSqm = item.areaSqm;
    final finishing = item.attributes['finishing']?.toString().trim();
    final isRent = item.isRent;
    final opLabel = isRent == null
        ? null
        : (isRent
              ? (isArabic ? 'للإيجار' : 'For Rent')
              : (isArabic ? 'للبيع' : 'For Sale'));
    final isCompactH = MediaQuery.sizeOf(context).height < 640;
    final railGap = isCompactH ? 6.0 : AppSpacing.sm + 2;
    final railButtonSize = isCompactH ? 38.0 : 44.0;
    final segmentCount = totalSegments.clamp(1, 6);
    final activeSegment = activeIndex % segmentCount;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isCompactH ? AppSpacing.md : AppSpacing.lg,
          (isCompactH ? 4.0 : AppSpacing.sm) + extraTopPadding,
          isCompactH ? AppSpacing.md : AppSpacing.lg,
          isCompactH ? 6.0 : AppSpacing.sm,
        ),
        child: Column(
          children: [
            // 1. Top Segmented Progress Bar
            Row(
              children: List.generate(segmentCount, (i) {
                final fill = i < activeSegment
                    ? 1.0
                    : (i == activeSegment ? progress.clamp(0.0, 1.0) : 0.0);
                return Expanded(
                  child: Container(
                    height: 3.5,
                    margin: EdgeInsetsDirectional.only(
                      end: i == segmentCount - 1 ? 0 : 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.3),
                      borderRadius: AppRadii.full,
                    ),
                    child: FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: fill,
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: AppRadii.full,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            SizedBox(height: isCompactH ? 6 : AppSpacing.md),

            // 2. Top Controls Row: Close (optional when embedded), Live Preview Pill, Mute/Play
            Row(
              children: [
                if (showCloseButton) ...[
                  _ReelCircleIcon(icon: Icons.close_rounded, onTap: onClose),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Align(
                    alignment: showCloseButton
                        ? Alignment.center
                        : AlignmentDirectional.centerStart,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isCompactH ? 10 : 14,
                        vertical: isCompactH ? 5 : 7,
                      ),
                      decoration: BoxDecoration(
                        color: DealOneTokens.navy.withValues(alpha: 0.78),
                        borderRadius: AppRadii.full,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: DealOneTokens.amberWarm,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              isArabic ? 'جولة فيديو • HD' : 'Video Tour • HD',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isCompactH ? 11 : 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ReelCircleIcon(
                      icon: isMuted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      onTap: onToggleMute,
                    ),
                    const SizedBox(width: 6),
                    _ReelCircleIcon(
                      icon: isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      onTap: onTogglePlay,
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 6),

            // 3. Bottom-Start Property Info (Right in RTL) + End Action Rail (Left in RTL)
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SingleChildScrollView(
                  reverse: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Seller Row
                      Row(
                        children: [
                          DealOneAvatar(
                            imageUrl: item.sellerAvatarUrl,
                            fallbackText: item.sellerName,
                            size: 38,
                            isVerified: true,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.sellerName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (item.locationDisplay.isNotEmpty)
                                  Text(
                                    item.locationDisplay,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.8),
                                      fontSize: 11.5,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // Operation Badge + Area Pill
                      if (opLabel != null || areaSqm != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (opLabel != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isRent == true
                                        ? const Color(0xFF0EA5E9)
                                        : DealOneTokens.navy.withValues(
                                            alpha: 0.9,
                                          ),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.28,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    opLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              if (areaSqm != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    isArabic ? '$areaSqm م²' : '$areaSqm m²',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),

                      // Property Title
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Location Line
                      if (item.locationDisplay.isNotEmpty)
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              size: 15,
                              color: DealOneTokens.amberWarm,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                item.locationDisplay,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: AppSpacing.sm),

                      // Amber Price Pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: const BoxDecoration(
                          color: DealOneTokens.amber,
                          borderRadius: AppRadii.md,
                        ),
                        child: Text(
                          formatDealOnePrice(
                            item.price,
                            currency: item.currency,
                            isArabic: isArabic,
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),

                      // Compact Specs Pill
                      if (rooms != null ||
                          baths != null ||
                          (finishing != null && finishing.isNotEmpty)) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: AppRadii.full,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.32),
                            ),
                          ),
                          child: Wrap(
                            spacing: 8,
                            children: [
                              if (rooms != null)
                                Text(
                                  isArabic ? '$rooms غرف' : '$rooms Beds',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (baths != null)
                                Text(
                                  isArabic ? '• $baths حمام' : '• $baths Baths',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (finishing != null && finishing.isNotEmpty)
                                Text(
                                  '• $finishing',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),

                // Vertical Action Rail (Left in RTL): Details, Inspection, Chat, Favorite, Share
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ReelRailAction(
                      key: const Key('reel_action_quick_details'),
                      icon: Icons.info_outline_rounded,
                      label: isArabic ? 'التفاصيل' : 'Details',
                      buttonSize: railButtonSize,
                      onTap: onQuickDetails ?? onOpenDetails,
                    ),
                    SizedBox(height: railGap),
                    if (onBookInspection != null) ...[
                      _ReelRailAction(
                        key: const Key('reel_action_book_inspection'),
                        icon: Icons.calendar_month_outlined,
                        label: isArabic ? 'معاينة' : 'Tour',
                        buttonSize: railButtonSize,
                        onTap: onBookInspection!,
                      ),
                      SizedBox(height: railGap),
                    ],
                    _ReelRailAction(
                      key: const Key('reel_action_chat'),
                      icon: Icons.chat_bubble_outline_rounded,
                      label: isArabic ? 'محادثة' : 'Chat',
                      buttonSize: railButtonSize,
                      onTap: onOpenChat,
                    ),
                    SizedBox(height: railGap),
                    _ReelRailAction(
                      key: const Key('reel_action_favorite'),
                      icon: isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      iconColor: isFavorite
                          ? DealOneTokens.dangerRed
                          : Colors.white,
                      label: item.favoritesCount > 0
                          ? '${item.favoritesCount}'
                          : (isArabic ? 'مفضلة' : 'Save'),
                      buttonSize: railButtonSize,
                      onTap: onToggleFavorite,
                    ),
                    SizedBox(height: railGap),
                    _ReelRailAction(
                      key: const Key('reel_action_share'),
                      icon: Icons.share_outlined,
                      label: isArabic ? 'مشاركة' : 'Share',
                      buttonSize: railButtonSize,
                      onTap: onShare,
                    ),
                  ],
                ),
              ],
            ),
                ),
              ),
            ),

            SizedBox(height: isCompactH ? 8 : AppSpacing.md),

            // 4. Bottom CTA Row (Full Details + Amber Call Button)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    key: const Key('reel_open_details_button'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DealOneTokens.navy,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: Size(0, isCompactH ? 42 : 48),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadii.md,
                      ),
                    ),
                    onPressed: onOpenDetails,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text(
                      isArabic
                          ? 'عرض تفاصيل العقار كاملة'
                          : 'View Full Property Details',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isCompactH ? 12.5 : 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Material(
                  color: DealOneTokens.amber,
                  borderRadius: AppRadii.md,
                  child: InkWell(
                    onTap: onCallSeller,
                    borderRadius: AppRadii.md,
                    child: SizedBox(
                      width: isCompactH ? 42 : 48,
                      height: isCompactH ? 42 : 48,
                      child: const Icon(
                        Icons.phone_in_talk_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReelCircleIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ReelCircleIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DealOneTokens.navy.withValues(alpha: 0.72),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

class _ReelRailAction extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final double buttonSize;
  final VoidCallback onTap;

  const _ReelRailAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.buttonSize = 44,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: buttonSize,
            height: buttonSize,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.44),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
            ),
            child: Icon(icon, size: buttonSize * 0.48, color: iconColor),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
