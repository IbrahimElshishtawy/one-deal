import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/real_estate/presentation/pages/request_inspection_page.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Arguments passed to [InspectionRequestSuccessPage].
class InspectionSuccessArgs {
  final BookingEntity? booking;
  final RequestInspectionArgs? fallbackArgs;
  final DateTime? selectedDate;
  final String? selectedTime24h;

  const InspectionSuccessArgs({
    this.booking,
    this.fallbackArgs,
    this.selectedDate,
    this.selectedTime24h,
  });
}

/// Inspection Request Sent Successfully Screen matching `Sent successfully.png`.
class InspectionRequestSuccessPage extends StatelessWidget {
  final InspectionSuccessArgs? args;

  const InspectionRequestSuccessPage({super.key, this.args});

  static const List<String> _arWeekdays = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _enWeekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _arMonths = [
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

  static const List<String> _enMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatDate(DateTime date, bool isArabic) {
    final wd = isArabic
        ? _arWeekdays[date.weekday - 1]
        : _enWeekdays[date.weekday - 1];
    final m = isArabic ? _arMonths[date.month - 1] : _enMonths[date.month - 1];
    return isArabic
        ? '$wd، ${date.day} $m ${date.year}'
        : '$wd, ${date.day} $m ${date.year}';
  }

  String _formatTime(String raw, bool isArabic) {
    final parts = raw.split(':');
    if (parts.length != 2) return raw;
    final h = int.tryParse(parts[0]) ?? 12;
    final min = parts[1].padLeft(2, '0');
    final isPm = h >= 12;
    final h12 = (h % 12 == 0 ? 12 : h % 12).toString().padLeft(2, '0');
    return isArabic
        ? '$h12:$min ${isPm ? 'م' : 'ص'}'
        : '$h12:$min ${isPm ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final hPad = context.horizontalScreenPadding;

    final booking = args?.booking;
    final fallback = args?.fallbackArgs;
    final code = booking?.referenceCode?.isNotEmpty == true
        ? booking!.referenceCode!
        : 'DL-${(booking?.id.length ?? 0) >= 4 ? booking!.id.substring(0, 4).toUpperCase() : '1095'}';
    final title = booking?.title.isNotEmpty == true
        ? booking!.title
        : (fallback?.title ??
              (isArabic ? 'معاينة عقارية' : 'Property Viewing'));
    final location = booking?.address.isNotEmpty == true
        ? booking!.address
        : (fallback?.location ?? '');
    final imageUrl = booking?.imageUrl ?? fallback?.imageUrl;
    final price = booking?.price ?? fallback?.price;
    final currency = booking?.currency ?? fallback?.currency ?? 'EGP';
    final isRent =
        (booking?.listingKind ?? '').toLowerCase() == 'rent' ||
        (fallback?.isRent ?? false);
    final sellerName = booking?.providerName.isNotEmpty == true
        ? booking!.providerName
        : (fallback?.sellerName ?? (isArabic ? 'المعلن' : 'Advertiser'));
    final isVerified =
        (booking?.isProviderVerified ?? false) ||
        (fallback?.isVerifiedSeller ?? false);
    final date = booking?.bookingDate ?? args?.selectedDate ?? DateTime.now();
    final timeRaw = booking?.bookingTime ?? args?.selectedTime24h ?? '16:30';

    final priceText = price != null
        ? formatDealOnePrice(
            price,
            currency: currency,
            isArabic: isArabic,
            unitSuffix: isRent ? (isArabic ? 'شهرياً' : 'mo') : null,
          )
        : null;

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            hPad,
            AppSpacing.xxl,
            hPad,
            AppSpacing.xxxl,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Concentric Success Check Badge
                    Center(
                      child: Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: DealOneTokens.successGreen.withValues(
                            alpha: 0.14,
                          ),
                          border: Border.all(
                            color: DealOneTokens.successGreen.withValues(
                              alpha: 0.25,
                            ),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: DealOneTokens.successGreen,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // 2. Title & Subtitle
                    Text(
                      isArabic
                          ? 'تم إرسال طلب المعاينة بنجاح'
                          : 'Viewing Request Sent Successfully',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      isArabic
                          ? 'تم تسجيل طلبك وإضافته إلى المعاينات النشطة بانتظار تأكيد المعلن أو المستشار العقاري.'
                          : 'Your request has been registered and added to Active Previews awaiting confirmation from the advertiser or real estate advisor.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 3. Summary Card
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: DealOneTokens.cardDecoration(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Code & Pending Badge
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        isArabic
                                            ? 'رقم الطلب: $code'
                                            : 'Request #$code',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: DealOneTokens.textPrimaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    InkWell(
                                      key: const Key('copy_booking_code_btn'),
                                      borderRadius: BorderRadius.circular(6),
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: code),
                                        );
                                        ScaffoldMessenger.of(context)
                                          ..hideCurrentSnackBar()
                                          ..showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                isArabic
                                                    ? 'تم نسخ رقم الطلب: $code'
                                                    : 'Request code copied: $code',
                                              ),
                                              duration: const Duration(
                                                seconds: 2,
                                              ),
                                            ),
                                          );
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.copy_rounded,
                                          size: 16,
                                          color: DealOneTokens.textSecondaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF422006)
                                      : const Color(0xFFFEF3C7),
                                  borderRadius: AppRadii.full,
                                  border: Border.all(
                                    color: DealOneTokens.amber.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: const BoxDecoration(
                                        color: DealOneTokens.navy,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isArabic
                                          ? 'بانتظار التأكيد'
                                          : 'Awaiting Confirmation',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? const Color(0xFFFDE68A)
                                            : DealOneTokens.navy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            child: Divider(
                              height: 1,
                              color: DealOneTokens.cardBorderOf(context),
                            ),
                          ),

                          // Property Row
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: AppRadii.md,
                                child: SizedBox(
                                  width: 82,
                                  height: 82,
                                  child: imageUrl != null && imageUrl.isNotEmpty
                                      ? AppNetworkImage(
                                          imageUrl: imageUrl,
                                          fit: BoxFit.cover,
                                          fallbackIcon:
                                              Icons.home_work_outlined,
                                        )
                                      : Container(
                                          color: DealOneTokens.softTileBgOf(
                                            context,
                                          ),
                                          child: const Icon(
                                            Icons.home_work_outlined,
                                            size: 30,
                                            color: DealOneTokens.navy,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: DealOneTokens.textPrimaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                    if (location.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.location_on_rounded,
                                            size: 14,
                                            color:
                                                DealOneTokens.textSecondaryOf(
                                                  context,
                                                ),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              location,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color:
                                                    DealOneTokens.textSecondaryOf(
                                                      context,
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    if (priceText != null) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        priceText,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                          color: DealOneTokens.amber,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Selected Date & Time Box
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: DealOneTokens.softTileBgOf(context),
                              borderRadius: AppRadii.md,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: DealOneTokens.cardSurfaceOf(context),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.calendar_month_outlined,
                                    size: 18,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isArabic
                                            ? 'الموعد المختار:'
                                            : 'Selected Appointment:',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: DealOneTokens.textSecondaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_formatDate(date, isArabic)} • ${_formatTime(timeRaw, isArabic)}',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: DealOneTokens.textPrimaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Advertiser Row
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 15,
                                backgroundColor: DealOneTokens.softTileBgOf(
                                  context,
                                ),
                                child: Text(
                                  sellerName.isNotEmpty
                                      ? sellerName.characters.first
                                      : 'D',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isArabic
                                      ? 'المعلن: $sellerName'
                                      : 'Advertiser: $sellerName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                              if (isVerified)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_outlined,
                                      size: 15,
                                      color: DealOneTokens.textPrimaryOf(
                                        context,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isArabic ? 'هوية موثقة' : 'Verified ID',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: DealOneTokens.textPrimaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // 4. Info Callout Banner
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : const Color(0xFFF1F5FB),
                        borderRadius: AppRadii.lg,
                        border: Border.all(
                          color: DealOneTokens.cardBorderOf(context),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurface
                                  : const Color(0xFFE2EBF7),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              isArabic
                                  ? 'سيتواصل معك المعلن لتأكيد موعد الحضور. يمكنك متابعة حالة الطلب ومسار الخريطة في أي وقت من قسم المعاينات النشطة.'
                                  : 'The advertiser will contact you to confirm attendance. You can track status and route directions anytime from Active Previews.',
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // 5. Primary CTA: Active Previews
                    ElevatedButton.icon(
                      key: const Key('inspection_success_active_previews_btn'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DealOneTokens.navy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadii.md,
                        ),
                      ),
                      onPressed: () =>
                          context.pushReplacement(RouteNames.activePreviews),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                      label: Text(
                        isArabic
                            ? 'عرض المعاينات النشطة'
                            : 'View Active Previews',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // 6. Secondary CTA: Back to Home
                    OutlinedButton(
                      key: const Key('inspection_success_home_btn'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: DealOneTokens.cardSurfaceOf(context),
                        foregroundColor: DealOneTokens.textPrimaryOf(context),
                        side: BorderSide(
                          color: DealOneTokens.cardBorderOf(context),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadii.md,
                        ),
                      ),
                      onPressed: () => context.go(RouteNames.realEstate),
                      child: Text(
                        isArabic ? 'العودة إلى الرئيسية' : 'Back to Home',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
