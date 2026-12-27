import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Module 3: Viewing Appointment Card matching the Deal One Dark Mode RTL design.
class ViewingAppointmentCard extends StatelessWidget {
  final PropertyViewing viewing;
  final VoidCallback onPropertyTap;
  final VoidCallback onDirectionsTap;
  final VoidCallback onChatTap;
  final VoidCallback onRescheduleTap;
  final VoidCallback onCancelTap;
  final VoidCallback onReviewTap;

  const ViewingAppointmentCard({
    super.key,
    required this.viewing,
    required this.onPropertyTap,
    required this.onDirectionsTap,
    required this.onChatTap,
    required this.onRescheduleTap,
    required this.onCancelTap,
    required this.onReviewTap,
  });

  static const Color _surface = Color(0xFF1A1D21);
  static const Color _border = Color(0xFF2A2F36);
  static const Color _amber = Color(0xFFF59E0B);

  Color _statusColor(ViewingStatus status) {
    switch (status) {
      case ViewingStatus.confirmed:
        return const Color(0xFF22C55E);
      case ViewingStatus.pending:
        return _amber;
      case ViewingStatus.completed:
        return const Color(0xFF3B82F6);
      case ViewingStatus.cancelled:
        return const Color(0xFFEF4444);
    }
  }

  String _formatDateTimeAr(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = target.difference(today).inDays;

    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minuteStr = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'م' : 'ص';
    final timeStr = '$hour12:$minuteStr $period';

    if (diffDays == 0) return 'اليوم • $timeStr';
    if (diffDays == 1) return 'غداً • $timeStr';

    const weekdays = [
      'الإثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    final weekday = weekdays[(dt.weekday - 1).clamp(0, 6)];
    final month = months[(dt.month - 1).clamp(0, 11)];
    return '$weekday ${dt.day} $month • $timeStr';
  }

  String _formatPrice(double price, String currency) {
    final formatted = NumberFormat('#,##0', 'en_US').format(price.round());
    final unit = currency.toUpperCase() == 'EGP' ? 'ج.م' : currency;
    return '$formatted $unit';
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(viewing.status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Status pill (right in RTL) + Date/Time pill (left in RTL)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      viewing.status.labelAr,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Spacer(),
              Flexible(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _amber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _amber.withValues(alpha: 0.28),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    _formatDateTimeAr(viewing.scheduledAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFFCD34D),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Middle Row: Property Thumbnail + Title, Location, Price
          InkWell(
            onTap: onPropertyTap,
            borderRadius: BorderRadius.circular(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: viewing.thumbnailUrl != null &&
                          viewing.thumbnailUrl!.isNotEmpty
                      ? AppNetworkImage(
                          imageUrl: viewing.thumbnailUrl!,
                          width: 82,
                          height: 76,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 82,
                          height: 76,
                          color: const Color(0xFF252A34),
                          child: const Icon(
                            Icons.home_work_rounded,
                            color: Colors.white54,
                            size: 28,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        viewing.propertyTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: Color(0xFF94A3B8),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              viewing.locationText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatPrice(viewing.price, viewing.currency),
                        style: const TextStyle(
                          color: _amber,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: _border),
          const SizedBox(height: 10),

          // Agent & Viewing Type Row
          Row(
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        viewing.sellerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (viewing.isSellerVerified) ...[
                      const SizedBox(width: 5),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: Color(0xFF3B82F6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Text(
                  viewing.viewingType.labelAr,
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Contextual Action Row
          _buildActionRow(),
        ],
      ),
    );
  }

  Widget _buildActionRow() {
    switch (viewing.status) {
      case ViewingStatus.confirmed:
        return Row(
          children: [
            Expanded(
              child: _CardActionButton(
                label: 'الاتجاهات',
                icon: Icons.location_on_outlined,
                backgroundColor: _amber,
                foregroundColor: const Color(0xFF111827),
                onTap: onDirectionsTap,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CardActionButton(
                label: 'محادثة',
                icon: Icons.chat_bubble_outline_rounded,
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: const Color(0xFF60A5FA),
                borderColor: const Color(0xFF334155),
                onTap: onChatTap,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CardActionButton(
                label: 'تعديل الموعد',
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                borderColor: _border,
                onTap: onRescheduleTap,
              ),
            ),
          ],
        );

      case ViewingStatus.pending:
        return Row(
          children: [
            Expanded(
              child: _CardActionButton(
                label: 'محادثة',
                icon: Icons.chat_bubble_outline_rounded,
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: const Color(0xFF60A5FA),
                borderColor: const Color(0xFF334155),
                onTap: onChatTap,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CardActionButton(
                label: 'إلغاء الموعد',
                backgroundColor: Colors.transparent,
                foregroundColor: const Color(0xFFF87171),
                borderColor: const Color(0xFFEF4444).withValues(alpha: 0.55),
                onTap: onCancelTap,
              ),
            ),
          ],
        );

      case ViewingStatus.completed:
        return Row(
          children: [
            Expanded(
              child: _CardActionButton(
                label: viewing.userRating != null
                    ? 'تم التقييم (${viewing.userRating}/5)'
                    : 'تقييم المعاينة',
                icon: Icons.star_outline_rounded,
                backgroundColor: _amber,
                foregroundColor: const Color(0xFF111827),
                onTap: onReviewTap,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CardActionButton(
                label: 'محادثة',
                icon: Icons.chat_bubble_outline_rounded,
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: const Color(0xFF60A5FA),
                borderColor: const Color(0xFF334155),
                onTap: onChatTap,
              ),
            ),
          ],
        );

      case ViewingStatus.cancelled:
        return Row(
          children: [
            Expanded(
              child: _CardActionButton(
                label: 'إعادة الحجز',
                backgroundColor: Colors.transparent,
                foregroundColor: _amber,
                borderColor: _amber.withValues(alpha: 0.55),
                onTap: onRescheduleTap,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CardActionButton(
                label: 'عرض العقار',
                backgroundColor: const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                borderColor: _border,
                onTap: onPropertyTap,
              ),
            ),
          ],
        );
    }
  }
}

class _CardActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final VoidCallback onTap;

  const _CardActionButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    this.icon,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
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
                if (icon != null) ...[
                  Icon(icon, size: 15, color: foregroundColor),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: foregroundColor,
                    fontSize: 12.5,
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
