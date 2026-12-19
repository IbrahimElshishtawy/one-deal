import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_section_chrome.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_colors.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/real_estate/presentation/pages/inspection_request_success_page.dart';
import 'package:market_space/features/real_estate/presentation/widgets/inspection_calendar_modal.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Arguments passed to [RequestInspectionPage].
class RequestInspectionArgs {
  final String? listingId;
  final String title;
  final String location;
  final double? price;
  final String currency;
  final bool isRent;
  final String? imageUrl;
  final String sellerName;
  final bool isVerifiedSeller;
  final String? sellerRoleLabel;

  const RequestInspectionArgs({
    this.listingId,
    required this.title,
    required this.location,
    this.price,
    this.currency = 'EGP',
    this.isRent = false,
    this.imageUrl,
    required this.sellerName,
    this.isVerifiedSeller = false,
    this.sellerRoleLabel,
  });

  factory RequestInspectionArgs.fromListing(
    ListingItem item, {
    required bool isArabic,
  }) {
    final isRent =
        item.listingKind.toLowerCase() == 'rent' ||
        item.categorySlug.contains('rent');
    return RequestInspectionArgs(
      listingId: item.id,
      title: item.title,
      location: item.localizedLocation(isArabic ? 'ar' : 'en'),
      price: item.price,
      currency: item.currency,
      isRent: isRent,
      imageUrl: item.primaryImageUrl,
      sellerName: item.sellerName.isNotEmpty
          ? item.sellerName
          : (isArabic ? 'المعلن' : 'Advertiser'),
      isVerifiedSeller: item.isVerified,
      sellerRoleLabel: item.sellerType == 'individual'
          ? (isArabic ? 'مالك' : 'Owner')
          : (isArabic ? 'مكتب عقاري' : 'Agency'),
    );
  }

  factory RequestInspectionArgs.fromBooking(BookingEntity booking) {
    final isRent = (booking.listingKind ?? '').toLowerCase() == 'rent';
    return RequestInspectionArgs(
      listingId: booking.listingId,
      title: booking.title,
      location: booking.address,
      price: booking.price,
      currency: booking.currency,
      isRent: isRent,
      imageUrl: booking.imageUrl,
      sellerName: booking.providerName,
      isVerifiedSeller: booking.isProviderVerified,
    );
  }
}

/// Dedicated Request an Inspection Screen matching `Request an inspection.png`.
/// Connected to `POST /bookings` via `bookingsProvider` and opens
/// [InspectionCalendarModal] & [InspectionRequestSuccessPage].
class RequestInspectionPage extends ConsumerStatefulWidget {
  final RequestInspectionArgs args;

  const RequestInspectionPage({super.key, required this.args});

  @override
  ConsumerState<RequestInspectionPage> createState() =>
      _RequestInspectionPageState();
}

class _RequestInspectionPageState extends ConsumerState<RequestInspectionPage> {
  final _notesController = TextEditingController();
  late DateTime _selectedDate;
  late List<DateTime> _quickDays;
  String _selectedTime24h = '16:30';
  String _viewingType = 'ON_SITE'; // ON_SITE | LIVE_VIDEO
  String? _customTime24h;
  bool _submitting = false;

  static const List<({String value24h, String labelAr, String labelEn})>
  _presetSlots = [
    (value24h: '14:00', labelAr: '02:00 م', labelEn: '02:00 PM'),
    (value24h: '16:30', labelAr: '04:30 م', labelEn: '04:30 PM'),
    (value24h: '18:00', labelAr: '06:00 م', labelEn: '06:00 PM'),
    (value24h: '19:30', labelAr: '07:30 م', labelEn: '07:30 PM'),
  ];

  static const List<String> _arShortWeekdays = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _enShortWeekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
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

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final base = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    _quickDays = List<DateTime>.generate(4, (i) => base.add(Duration(days: i)));
    _selectedDate = _quickDays.first;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _format24hLabel(String hhmm, bool isArabic) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return hhmm;
    final hour24 = int.tryParse(parts[0]) ?? 12;
    final min = parts[1].padLeft(2, '0');
    final isPm = hour24 >= 12;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final hStr = hour12.toString().padLeft(2, '0');
    return isArabic
        ? '$hStr:$min ${isPm ? 'م' : 'ص'}'
        : '$hStr:$min ${isPm ? 'PM' : 'AM'}';
  }

  Future<void> _openCalendarModal() async {
    final picked = await InspectionCalendarModal.show(
      context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        if (!_quickDays.any((d) => _isSameDay(d, picked))) {
          _quickDays = [picked, ..._quickDays.take(3)];
        }
      });
    }
  }

  Future<void> _pickCustomTime() async {
    final parts = _selectedTime24h.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 16,
      minute: int.tryParse(parts.last) ?? 30,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null && mounted) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      final value = '$hh:$mm';
      setState(() {
        _customTime24h = value;
        _selectedTime24h = value;
      });
    }
  }

  Future<void> _submitInspectionRequest() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final session = ref.read(sessionProvider);
    if (!session.isAuthenticated) {
      context.push(RouteNames.login);
      return;
    }

    if (_submitting) return;
    setState(() => _submitting = true);

    final notes = _notesController.text.trim();
    final created = await ref
        .read(bookingsProvider.notifier)
        .createBookingAndReturn(
          CreateBookingPayload(
            listingId: widget.args.listingId,
            title: widget.args.title,
            providerName: widget.args.sellerName,
            category: BookingCategory.realEstate,
            type: BookingType.propertyViewing,
            date: _selectedDate,
            timeSlot: _selectedTime24h,
            address: widget.args.location.isNotEmpty
                ? widget.args.location
                : widget.args.title,
            notes: notes.isEmpty ? null : notes,
          ),
        );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (created != null) {
      context.pushReplacement(
        RouteNames.inspectionSuccess,
        extra: InspectionSuccessArgs(
          booking: created,
          fallbackArgs: widget.args,
          selectedDate: _selectedDate,
          selectedTime24h: _selectedTime24h,
        ),
      );
      return;
    }

    final err = ref.read(bookingsProvider).mutationError;
    final message = err != null
        ? ErrorPresenter.present(err, isArabic: isArabic).message
        : (isArabic
              ? 'تعذر إرسال طلب المعاينة. يرجى المحاولة مرة أخرى.'
              : 'Could not submit viewing request. Please try again.');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: DealOneTokens.dangerRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = AppColors.isDark(context);
    final hPad = context.horizontalScreenPadding;
    final monthHeader = isArabic
        ? '${_arMonths[_selectedDate.month - 1]} ${_selectedDate.year}'
        : '${_enMonths[_selectedDate.month - 1]} ${_selectedDate.year}';

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'طلب معاينة' : 'Request Inspection',
              showBackButton: true,
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  AppSpacing.xs,
                  hPad,
                  AppSpacing.xxxl,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Property Summary Card
                          _PropertySummaryCard(
                            args: widget.args,
                            isArabic: isArabic,
                          ),
                          const SizedBox(height: AppSpacing.xl),

                          // 1.5 Viewing Type Toggle (On-Site vs Live Video)
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  selected: _viewingType == 'ON_SITE',
                                  onSelected: (_) =>
                                      setState(() => _viewingType = 'ON_SITE'),
                                  avatar: const Icon(
                                    Icons.location_on_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    isArabic ? 'معاينة في الموقع' : 'On-Site',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: ChoiceChip(
                                  selected: _viewingType == 'LIVE_VIDEO',
                                  onSelected: (_) => setState(
                                    () => _viewingType = 'LIVE_VIDEO',
                                  ),
                                  avatar: const Icon(
                                    Icons.videocam_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    isArabic ? 'معاينة فيديو Live' : 'Live Video',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // 2. Choose Suitable Day Section
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_month_outlined,
                                size: 20,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  isArabic
                                      ? 'اختر اليوم المناسب'
                                      : 'Choose a Suitable Day',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                              Text(
                                monthHeader,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: DealOneTokens.textSecondaryOf(context),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),

                          Row(
                            children: _quickDays.map((day) {
                              final selected = _isSameDay(day, _selectedDate);
                              final wdLabel = isArabic
                                  ? _arShortWeekdays[day.weekday - 1]
                                  : _enShortWeekdays[day.weekday - 1];
                              final mLabel = isArabic
                                  ? _arMonths[day.month - 1]
                                  : _enMonths[day.month - 1];
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: _DayOptionCard(
                                    weekday: wdLabel,
                                    dayNumber: '${day.day}',
                                    monthLabel: mLabel,
                                    selected: selected,
                                    onTap: () =>
                                        setState(() => _selectedDate = day),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          Center(
                            child: TextButton(
                              key: const Key(
                                'request_inspection_more_days_btn',
                              ),
                              onPressed: _openCalendarModal,
                              child: Text(
                                isArabic
                                    ? 'عرض باقي الأيام المتاحة'
                                    : 'View other available days',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                  color: DealOneTokens.textPrimaryOf(context),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // 3. Choose Suitable Time Section
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 20,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  isArabic
                                      ? 'اختر الوقت المناسب'
                                      : 'Choose a Suitable Time',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 15,
                                    color: DealOneTokens.textSecondaryOf(
                                      context,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isArabic
                                        ? '30 دقيقة للمعاينة'
                                        : '30 min viewing',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: DealOneTokens.textSecondaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),

                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 3.1,
                            children: _presetSlots.map((slot) {
                              final selected =
                                  _selectedTime24h == slot.value24h;
                              return _TimeSlotTile(
                                label: isArabic ? slot.labelAr : slot.labelEn,
                                selected: selected,
                                onTap: () => setState(() {
                                  _selectedTime24h = slot.value24h;
                                }),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),

                          // Custom time picker button
                          OutlinedButton.icon(
                            key: const Key(
                              'request_inspection_custom_time_btn',
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor:
                                  _customTime24h != null &&
                                      _selectedTime24h == _customTime24h
                                  ? DealOneTokens.navy
                                  : DealOneTokens.cardSurfaceOf(context),
                              foregroundColor:
                                  _customTime24h != null &&
                                      _selectedTime24h == _customTime24h
                                  ? Colors.white
                                  : DealOneTokens.textPrimaryOf(context),
                              side: BorderSide(
                                color: DealOneTokens.cardBorderOf(context),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadii.md,
                              ),
                            ),
                            onPressed: _pickCustomTime,
                            icon: const Icon(
                              Icons.edit_calendar_outlined,
                              size: 18,
                            ),
                            label: Text(
                              _customTime24h != null &&
                                      _selectedTime24h == _customTime24h
                                  ? (isArabic
                                        ? 'موعد مخصص: ${_format24hLabel(_customTime24h!, true)}'
                                        : 'Custom time: ${_format24hLabel(_customTime24h!, false)}')
                                  : (isArabic
                                        ? 'إختيار موعد آخر'
                                        : 'Choose another time'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),

                          // 4. Additional Notes (Optional)
                          Row(
                            children: [
                              Icon(
                                Icons.notes_rounded,
                                size: 20,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: isArabic
                                            ? 'ملاحظات إضافية '
                                            : 'Additional Notes ',
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w900,
                                          color: DealOneTokens.textPrimaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                      TextSpan(
                                        text: isArabic
                                            ? '(اختياري)'
                                            : '(Optional)',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: DealOneTokens.textSecondaryOf(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Text(
                                isArabic ? 'بحد أقصى 150 حرف' : 'Max 150 chars',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: DealOneTokens.textSecondaryOf(context),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          Container(
                            decoration: DealOneTokens.cardDecoration(context),
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _notesController,
                                  maxLines: 3,
                                  maxLength: 150,
                                  decoration: InputDecoration(
                                    hintText: isArabic
                                        ? 'اكتب أي ملاحظة للمعلن أو وقت مفضل للوصول...'
                                        : 'Write any note for the advertiser or preferred arrival time...',
                                    border: InputBorder.none,
                                    counterText: '',
                                    hintStyle: TextStyle(
                                      fontSize: 13.5,
                                      color: DealOneTokens.textSecondaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: Text(
                                    isArabic
                                        ? 'مرئي للمالك فقط'
                                        : 'Visible to owner only',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: DealOneTokens.textSecondaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // 5. Free Inspection Trust Card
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
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.darkSurface
                                        : const Color(0xFFE2EBF7),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.verified_user_outlined,
                                    size: 20,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Text(
                                    isArabic
                                        ? 'المعاينة مجانية تماماً وبدون أي عمولات مسبقة. يتم تأكيد الحجز والتواصل عبر منصة Deal One مباشرة.'
                                        : 'Viewing is completely free with no upfront fees. Confirmation and communication happen directly through Deal One.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.45,
                                      color: DealOneTokens.textSecondaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),

                          // 6. Primary Submit CTA
                          ElevatedButton.icon(
                            key: const Key('request_inspection_submit_btn'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DealOneTokens.navy,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadii.md,
                              ),
                            ),
                            onPressed: _submitting
                                ? null
                                : _submitInspectionRequest,
                            icon: _submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 20,
                                  ),
                            label: Text(
                              isArabic
                                  ? 'تأكيد طلب المعاينة'
                                  : 'Confirm Viewing Request',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            isArabic
                                ? 'سيتم إرسال طلبك وإضافته إلى المعاينات النشطة بعد التأكيد'
                                : 'Your request will be sent and added to Active Previews upon confirmation',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: DealOneTokens.textSecondaryOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PropertySummaryCard extends StatelessWidget {
  final RequestInspectionArgs args;
  final bool isArabic;

  const _PropertySummaryCard({required this.args, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final priceText = args.price != null
        ? formatDealOnePrice(
            args.price!,
            currency: args.currency,
            isArabic: isArabic,
            unitSuffix: args.isRent ? (isArabic ? 'شهرياً' : 'mo') : null,
          )
        : null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: DealOneTokens.cardDecoration(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: AppRadii.md,
            child: SizedBox(
              width: 88,
              height: 88,
              child: args.imageUrl != null && args.imageUrl!.isNotEmpty
                  ? AppNetworkImage(
                      imageUrl: args.imageUrl!,
                      fit: BoxFit.cover,
                      fallbackIcon: Icons.home_work_outlined,
                    )
                  : Container(
                      color: DealOneTokens.softTileBgOf(context),
                      child: const Icon(
                        Icons.home_work_outlined,
                        size: 32,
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
                  args.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 14,
                      color: DealOneTokens.navy,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        args.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (priceText != null)
                      Text(
                        priceText,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: DealOneTokens.amber,
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: DealOneTokens.softTileBgOf(context),
                        borderRadius: AppRadii.full,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (args.isVerifiedSeller) ...[
                            Icon(
                              Icons.verified_outlined,
                              size: 13,
                              color: DealOneTokens.textPrimaryOf(context),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              args.sellerRoleLabel != null
                                  ? '${args.sellerName} • ${args.sellerRoleLabel}'
                                  : args.sellerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayOptionCard extends StatelessWidget {
  final String weekday;
  final String dayNumber;
  final String monthLabel;
  final bool selected;
  final VoidCallback onTap;

  const _DayOptionCard({
    required this.weekday,
    required this.dayNumber,
    required this.monthLabel,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: selected
              ? DealOneTokens.navy
              : DealOneTokens.cardSurfaceOf(context),
          borderRadius: AppRadii.lg,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadii.lg,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              decoration: BoxDecoration(
                borderRadius: AppRadii.lg,
                border: Border.all(
                  color: selected
                      ? DealOneTokens.navy
                      : DealOneTokens.cardBorderOf(context),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    weekday,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? Colors.white.withValues(alpha: 0.85)
                          : DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dayNumber,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: selected
                          ? Colors.white
                          : DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    monthLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? Colors.white.withValues(alpha: 0.85)
                          : DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (selected)
          PositionedDirectional(
            top: -5,
            start: -4,
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: DealOneTokens.amberWarm,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 13,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}

class _TimeSlotTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TimeSlotTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? DealOneTokens.navy
          : DealOneTokens.cardSurfaceOf(context),
      borderRadius: AppRadii.md,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.md,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: AppRadii.md,
            border: Border.all(
              color: selected
                  ? DealOneTokens.navy
                  : DealOneTokens.cardBorderOf(context),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.access_time_rounded,
                size: 17,
                color: selected
                    ? Colors.white
                    : DealOneTokens.textSecondaryOf(context),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? Colors.white
                      : DealOneTokens.textPrimaryOf(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
