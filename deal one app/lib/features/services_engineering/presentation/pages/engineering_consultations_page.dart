import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/domain/repositories/bookings_repository.dart';
import 'package:market_space/features/services_engineering/presentation/navigation/engineering_navigation_config.dart';
import 'package:market_space/features/services_engineering/presentation/providers/services_home_providers.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Independent "My Consultations" center for Engineering Services buyers.
///
/// Reuses the existing [bookingsProvider] / [BookingsRepository] strictly
/// filtered to [BookingCategory.servicesEngineering] — zero duplicate models/APIs.
class EngineeringConsultationsPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;
  final String? initialConsultationId;

  const EngineeringConsultationsPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
    this.initialConsultationId,
  });

  @override
  ConsumerState<EngineeringConsultationsPage> createState() =>
      _EngineeringConsultationsPageState();
}

class _EngineeringConsultationsPageState
    extends ConsumerState<EngineeringConsultationsPage>
    with AutomaticKeepAliveClientMixin {
  EngineeringConsultationBucket _selectedBucket =
      EngineeringConsultationBucket.upcoming;

  @override
  bool get wantKeepAlive => true;

  bool _matchesBucket(
    BookingEntity item,
    EngineeringConsultationBucket bucket,
  ) {
    final now = DateTime.now();
    switch (bucket) {
      case EngineeringConsultationBucket.upcoming:
        return (item.status == BookingStatus.pending ||
                item.status == BookingStatus.confirmed) &&
            (item.bookingDate == null || item.bookingDate!.isAfter(now));
      case EngineeringConsultationBucket.pending:
        return item.status == BookingStatus.pending;
      case EngineeringConsultationBucket.confirmed:
        return item.status == BookingStatus.confirmed;
      case EngineeringConsultationBucket.inProgress:
        return item.rawStatus.toLowerCase().contains('progress') ||
            item.rawStatus.toLowerCase().contains('active');
      case EngineeringConsultationBucket.completed:
        return item.status == BookingStatus.completed;
      case EngineeringConsultationBucket.cancelled:
        return item.status == BookingStatus.cancelled ||
            item.status == BookingStatus.rejected;
    }
  }

  Future<void> _openNewConsultationSheet(bool isArabic) async {
    final notesController = TextEditingController();
    final addressController = TextEditingController();
    String selectedSpecialty = isArabic ? 'استشارة إنشائية' : 'Structural Consultation';
    bool isRemote = true;
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    String selectedTime = '10:00';

    final specialties = isArabic
        ? const [
            'استشارة إنشائية',
            'تصميم معماري',
            'تصميم داخلي وديكور',
            'أعمال كهرباء وميكانيكا (MEP)',
            'تكييف وتبريد (HVAC)',
            'سباكة وصرف صحي',
            'تشطيبات ومقاولات عامة',
            'إشراف هندسي ومعاينة موقع',
            'ترميم وتدعيم مباني',
            'مساحة ورفع مساحي',
            'تنسيق حدائق ولاندسكيب',
            'تراخيص وموافقات هندسية',
            'حصر كميات وتسعير (BOQ)',
            'طاقة شمسية وأنظمة ذكية',
          ]
        : const [
            'Structural Consultation',
            'Architectural Design',
            'Interior Design & Decor',
            'MEP Engineering',
            'HVAC & Cooling',
            'Plumbing & Sanitary',
            'Finishing & General Contracting',
            'Site Supervision & Inspection',
            'Structural Restoration & Retrofitting',
            'Land Surveying',
            'Landscape Architecture',
            'Building Permits & Licensing',
            'Quantity Surveying & BOQ',
            'Solar Energy & Smart Home',
          ];

    var locatingGps = false;
    final feed = ref.read(servicesHomeFeedProvider).valueOrNull;
    final providers = feed?.providers ?? const [];
    String? selectedProviderId =
        providers.isNotEmpty ? providers.first.id : null;
    String selectedProviderName = providers.isNotEmpty
        ? providers.first.name
        : (isArabic ? 'مقدم استشارة هندسية' : 'Engineering Consultant');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ServicesDarkTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.viewInsetsOf(ctx).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic ? 'طلب استشارة هندسية جديدة' : 'New Engineering Consultation',
                      style: const TextStyle(
                        color: ServicesDarkTokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (providers.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        initialValue: selectedProviderId,
                        dropdownColor: ServicesDarkTokens.surfaceElevated,
                        decoration: InputDecoration(
                          labelText: isArabic
                              ? 'المهندس / المكتب الهندسي'
                              : 'Engineer / Office',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: providers
                            .map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(p.name),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            final match = providers.firstWhere((p) => p.id == val);
                            setSheetState(() {
                              selectedProviderId = val;
                              selectedProviderName = match.name;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    DropdownButtonFormField<String>(
                      initialValue: selectedSpecialty,
                      dropdownColor: ServicesDarkTokens.surfaceElevated,
                      decoration: InputDecoration(
                        labelText: isArabic ? 'التخصص الهندسي' : 'Engineering Specialty',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: specialties
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setSheetState(() => selectedSpecialty = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(
                          value: true,
                          label: Text(isArabic ? 'عن بُعد' : 'Remote'),
                          icon: const Icon(Icons.videocam_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: false,
                          label: Text(isArabic ? 'حضورية' : 'On-site'),
                          icon: const Icon(Icons.location_on_outlined, size: 16),
                        ),
                      ],
                      selected: {isRemote},
                      onSelectionChanged: (set) =>
                          setSheetState(() => isRemote = set.first),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: isArabic
                            ? 'وصف المشكلة أو الاحتياج الهندسي'
                            : 'Describe your engineering need',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    if (!isRemote) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: addressController,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'عنوان الموقع' : 'Site Address',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          suffixIcon: IconButton(
                            tooltip: isArabic
                                ? 'تحديد الموقع من GPS'
                                : 'Use GPS Location',
                            onPressed: locatingGps
                                ? null
                                : () async {
                                    setSheetState(() => locatingGps = true);
                                    try {
                                      var perm =
                                          await Geolocator.checkPermission();
                                      if (perm == LocationPermission.denied) {
                                        perm = await Geolocator
                                            .requestPermission();
                                      }
                                      if (perm == LocationPermission.always ||
                                          perm ==
                                              LocationPermission.whileInUse) {
                                        final pos =
                                            await Geolocator.getCurrentPosition(
                                          locationSettings:
                                              const LocationSettings(
                                            accuracy: LocationAccuracy.high,
                                          ),
                                        );
                                        addressController.text =
                                            'GPS: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
                                      }
                                    } finally {
                                      setSheetState(() => locatingGps = false);
                                    }
                                  },
                            icon: locatingGps
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.my_location_rounded),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: selectedDate,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 60),
                                ),
                              );
                              if (picked != null) {
                                setSheetState(() => selectedDate = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today_rounded, size: 16),
                            label: Text(
                              '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedTime,
                            dropdownColor: ServicesDarkTokens.surfaceElevated,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            items: const ['10:00', '12:00', '15:00', '18:00']
                                .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setSheetState(() => selectedTime = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('submit_engineering_consultation_btn'),
                        onPressed: () async {
                          final payload = CreateBookingPayload(
                            providerAccountId: selectedProviderId,
                            category: BookingCategory.servicesEngineering,
                            type: BookingType.engineering,
                            title: selectedSpecialty,
                            providerName: selectedProviderName,
                            date: selectedDate,
                            timeSlot: selectedTime,
                            address: isRemote
                                ? (isArabic ? 'استشارة عن بُعد' : 'Remote Consultation')
                                : addressController.text.trim(),
                            notes: notesController.text.trim(),
                          );
                          final ok = await ref
                              .read(bookingsProvider.notifier)
                              .createBooking(payload);
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? (isArabic
                                            ? 'تم إرسال طلب الاستشارة بنجاح'
                                            : 'Consultation request submitted')
                                      : (isArabic
                                            ? 'تعذر إرسال طلب الاستشارة'
                                            : 'Failed to submit consultation'),
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: Text(
                          isArabic ? 'إرسال طلب الحجز' : 'Submit Consultation Request',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final bookingsState = ref.watch(bookingsProvider);

    return Scaffold(
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: widget.embeddedInShell ? null : const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        leading: widget.onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                onPressed: widget.onOpenDrawer,
              )
            : null,
        title: Text(
          isArabic ? 'استشاراتي الهندسية' : 'My Consultations',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            key: const Key('new_consultation_action_btn'),
            tooltip: isArabic ? 'طلب استشارة جديدة' : 'New Consultation',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => _openNewConsultationSheet(isArabic),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SizedBox(
              height: 50,
              child: ListView.separated(
                key: const PageStorageKey<String>(
                  'engineering_consultations_buckets',
                ),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: EngineeringConsultationBucket.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final bucket = EngineeringConsultationBucket.values[index];
                  final selected = bucket == _selectedBucket;
                  return ChoiceChip(
                    key: Key('consultation_bucket_${bucket.id}'),
                    label: Text(bucket.localizedLabel(isArabic)),
                    selected: selected,
                    selectedColor: ServicesDarkTokens.amber,
                    backgroundColor: ServicesDarkTokens.surface,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.black
                          : ServicesDarkTokens.textPrimary,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12,
                    ),
                    side: BorderSide(
                      color: selected
                          ? ServicesDarkTokens.amber
                          : ServicesDarkTokens.border,
                    ),
                    onSelected: (_) => setState(() => _selectedBucket = bucket),
                  );
                },
              ),
            ),
            Expanded(
              child: bookingsState.items.when(
                loading: () => const _ConsultationsSkeletonList(),
                error: (err, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isArabic
                            ? 'تعذر تحميل الاستشارات الهندسية'
                            : 'Failed to load consultations',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => ref
                            .read(bookingsProvider.notifier)
                            .loadBookings(refresh: true),
                        child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
                  ),
                ),
                data: (allBookings) {
                  final engineeringOnly = allBookings
                      .where(
                        (b) => b.category == BookingCategory.servicesEngineering,
                      )
                      .toList();
                  final filtered = engineeringOnly
                      .where((b) => _matchesBucket(b, _selectedBucket))
                      .toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.event_available_outlined,
                              size: 46,
                              color: ServicesDarkTokens.textSecondary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isArabic
                                  ? 'لا توجد استشارات في "${_selectedBucket.labelAr}" حالياً'
                                  : 'No consultations in "${_selectedBucket.labelEn}" yet',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ServicesDarkTokens.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () =>
                                  _openNewConsultationSheet(isArabic),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: Text(
                                isArabic
                                    ? 'طلب استشارة جديدة'
                                    : 'Request New Consultation',
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: ServicesDarkTokens.amber,
                    onRefresh: () => ref
                        .read(bookingsProvider.notifier)
                        .loadBookings(refresh: true),
                    child: ListView.separated(
                      key: PageStorageKey<String>(
                        'engineering_consultations_list_${_selectedBucket.id}',
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _ConsultationCard(
                        booking: filtered[index],
                        isArabic: isArabic,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsultationCard extends StatelessWidget {
  final BookingEntity booking;
  final bool isArabic;

  const _ConsultationCard({required this.booking, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final dateStr = booking.bookingDate != null
        ? '${booking.bookingDate!.year}-${booking.bookingDate!.month.toString().padLeft(2, '0')}-${booking.bookingDate!.day.toString().padLeft(2, '0')}'
        : '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ServicesDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ServicesDarkTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ServicesDarkTokens.amber.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  booking.rawStatus,
                  style: const TextStyle(
                    color: ServicesDarkTokens.amber,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            booking.providerName,
            style: const TextStyle(
              color: ServicesDarkTokens.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (dateStr.isNotEmpty || (booking.bookingTime?.isNotEmpty ?? false))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: ServicesDarkTokens.amber,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$dateStr ${booking.bookingTime ?? ''}'.trim(),
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (booking.referenceCode != null &&
                  booking.referenceCode!.isNotEmpty)
                Text(
                  '#${booking.referenceCode}',
                  style: const TextStyle(
                    color: ServicesDarkTokens.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              const Spacer(),
              if (booking.canContactProvider)
                TextButton.icon(
                  onPressed: () =>
                      context.go(RouteNames.engineeringConversations),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: Text(isArabic ? 'المحادثة' : 'Chat'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConsultationsSkeletonList extends StatelessWidget {
  const _ConsultationsSkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => Container(
        height: 108,
        decoration: BoxDecoration(
          color: ServicesDarkTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ServicesDarkTokens.border),
        ),
      ),
    );
  }
}
