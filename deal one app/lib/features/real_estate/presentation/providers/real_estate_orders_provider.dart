import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/navigation/domain/category_scope.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/data/repositories/bookings_repository_impl.dart';
import 'package:market_space/features/activity_hub/data/repositories/rfq_repository_impl.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';
import 'package:market_space/features/purchase_requests/domain/entities/purchase_request_entity.dart';

/// Filter tabs for the Real Estate Orders Center.
enum RealEstateOrderFilter {
  all,
  purchase,
  rental,
  reservation,
  viewing,
  quotation,
  completed,
  cancelled;

  String localizedLabel(bool isArabic) => switch (this) {
    RealEstateOrderFilter.all => isArabic ? 'الكل' : 'All',
    RealEstateOrderFilter.purchase => isArabic ? 'طلبات الشراء' : 'Purchase',
    RealEstateOrderFilter.rental => isArabic ? 'طلبات الإيجار' : 'Rental',
    RealEstateOrderFilter.reservation =>
      isArabic ? 'حجوزات الوحدات' : 'Reservations',
    RealEstateOrderFilter.viewing => isArabic ? 'طلبات المعاينة' : 'Viewings',
    RealEstateOrderFilter.quotation =>
      isArabic ? 'عروض الأسعار' : 'Quotes',
    RealEstateOrderFilter.completed => isArabic ? 'المكتملة' : 'Completed',
    RealEstateOrderFilter.cancelled => isArabic ? 'الملغاة' : 'Cancelled',
  };
}

enum RealEstateTransactionType {
  purchase,
  rental,
  reservation,
  viewing,
  quotation;

  String localizedLabel(bool isArabic) => switch (this) {
    RealEstateTransactionType.purchase => isArabic ? 'طلب شراء' : 'Purchase',
    RealEstateTransactionType.rental => isArabic ? 'طلب إيجار' : 'Rental',
    RealEstateTransactionType.reservation =>
      isArabic ? 'حجز وحدة' : 'Reservation',
    RealEstateTransactionType.viewing => isArabic ? 'طلب معاينة' : 'Viewing',
    RealEstateTransactionType.quotation =>
      isArabic ? 'عرض سعر وتفاوض' : 'Quotation',
  };
}

enum RealEstateRecordSource {
  purchaseRequest,
  booking,
  liveViewing,
  rfq,
  order,
}

/// Unified presentation record backed strictly by real Deal One backend entities
/// (PurchaseRequest, Booking, LiveViewingBooking, RFQ, Order).
@immutable
class RealEstateOrderRecord {
  final String id;
  final String referenceNumber;
  final String title;
  final String? imageUrl;
  final String sellerName;
  final String? listingId;
  final String? viewingId;
  final RealEstateRecordSource source;
  final RealEstateTransactionType transactionType;
  final bool isCompleted;
  final bool isCancelled;
  final String statusLabelAr;
  final String statusLabelEn;
  final Color statusColor;
  final double? amount;
  final String currency;
  final String? paymentStatus;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool canCancel;
  final String? rfqId;
  final String? actionableQuotationId;
  final String? notes;

  const RealEstateOrderRecord({
    required this.id,
    required this.referenceNumber,
    required this.title,
    required this.sellerName,
    required this.source,
    required this.transactionType,
    required this.isCompleted,
    required this.isCancelled,
    required this.statusLabelAr,
    required this.statusLabelEn,
    required this.statusColor,
    required this.createdAt,
    this.imageUrl,
    this.listingId,
    this.viewingId,
    this.amount,
    this.currency = 'EGP',
    this.paymentStatus,
    this.updatedAt,
    this.canCancel = false,
    this.rfqId,
    this.actionableQuotationId,
    this.notes,
  });

  String localizedStatus(bool isArabic) =>
      isArabic ? statusLabelAr : statusLabelEn;

  bool get canRespondToQuotation =>
      rfqId != null &&
      actionableQuotationId != null &&
      actionableQuotationId!.isNotEmpty;
}

@immutable
class RealEstateOrdersState {
  final CategoryScope scope;
  final List<RealEstateOrderRecord> records;
  final RealEstateOrderFilter activeFilter;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int currentPage;
  final Object? error;
  final Set<String> mutatingIds;

  const RealEstateOrdersState({
    required this.scope,
    this.records = const [],
    this.activeFilter = RealEstateOrderFilter.all,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.currentPage = 1,
    this.error,
    this.mutatingIds = const {},
  });

  List<RealEstateOrderRecord> get filteredRecords {
    return switch (activeFilter) {
      RealEstateOrderFilter.all => records,
      RealEstateOrderFilter.purchase => records
          .where((r) => r.transactionType == RealEstateTransactionType.purchase)
          .toList(growable: false),
      RealEstateOrderFilter.rental => records
          .where((r) => r.transactionType == RealEstateTransactionType.rental)
          .toList(growable: false),
      RealEstateOrderFilter.reservation => records
          .where(
            (r) => r.transactionType == RealEstateTransactionType.reservation,
          )
          .toList(growable: false),
      RealEstateOrderFilter.viewing => records
          .where((r) => r.transactionType == RealEstateTransactionType.viewing)
          .toList(growable: false),
      RealEstateOrderFilter.quotation => records
          .where(
            (r) => r.transactionType == RealEstateTransactionType.quotation,
          )
          .toList(growable: false),
      RealEstateOrderFilter.completed =>
        records.where((r) => r.isCompleted).toList(growable: false),
      RealEstateOrderFilter.cancelled =>
        records.where((r) => r.isCancelled).toList(growable: false),
    };
  }

  int countForFilter(RealEstateOrderFilter filter) {
    return switch (filter) {
      RealEstateOrderFilter.all => records.length,
      RealEstateOrderFilter.purchase => records
          .where((r) => r.transactionType == RealEstateTransactionType.purchase)
          .length,
      RealEstateOrderFilter.rental => records
          .where((r) => r.transactionType == RealEstateTransactionType.rental)
          .length,
      RealEstateOrderFilter.reservation => records
          .where(
            (r) => r.transactionType == RealEstateTransactionType.reservation,
          )
          .length,
      RealEstateOrderFilter.viewing => records
          .where((r) => r.transactionType == RealEstateTransactionType.viewing)
          .length,
      RealEstateOrderFilter.quotation => records
          .where(
            (r) => r.transactionType == RealEstateTransactionType.quotation,
          )
          .length,
      RealEstateOrderFilter.completed =>
        records.where((r) => r.isCompleted).length,
      RealEstateOrderFilter.cancelled =>
        records.where((r) => r.isCancelled).length,
    };
  }

  RealEstateOrdersState copyWith({
    List<RealEstateOrderRecord>? records,
    RealEstateOrderFilter? activeFilter,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? currentPage,
    Object? error,
    bool clearError = false,
    Set<String>? mutatingIds,
  }) {
    return RealEstateOrdersState(
      scope: scope,
      records: records ?? this.records,
      activeFilter: activeFilter ?? this.activeFilter,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      error: clearError ? null : (error ?? this.error),
      mutatingIds: mutatingIds ?? this.mutatingIds,
    );
  }
}

/// Manages Category-Scoped Real Estate transactions (Purchase Requests, Rentals,
/// Unit Reservations, Property Viewings, Live Viewings, RFQs/Quotations, Orders).
/// Isolated per [CategoryScope] so sections never leak or mix caches.
class ScopedRealEstateOrdersNotifier
    extends StateNotifier<RealEstateOrdersState> {
  static const int _pageSize = 20;

  final Ref _ref;
  final CategoryScope scope;

  ScopedRealEstateOrdersNotifier(
    this._ref,
    this.scope, {
    required bool autoLoad,
  }) : super(RealEstateOrdersState(scope: scope, isLoading: autoLoad)) {
    if (autoLoad) {
      loadInitial();
    }
  }

  void setFilter(RealEstateOrderFilter filter) {
    if (state.activeFilter == filter) return;
    state = state.copyWith(activeFilter: filter);
  }

  Future<void> loadInitial({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    final results = <RealEstateOrderRecord>[];
    Object? firstError;
    int succeededSources = 0;
    bool anySourceHasMore = false;

    // 1. Purchase / Rental / Reservation Requests
    try {
      final prRepo = _ref.read(purchaseRequestsRepositoryProvider);
      final requests = await prRepo.getMyRequests(
        categorySlug: scope.categorySlug,
      );
      succeededSources++;
      for (final req in requests) {
        if (_matchesPurchaseRequestScope(req)) {
          results.add(_mapPurchaseRequest(req));
        }
      }
    } catch (e) {
      firstError ??= e;
    }

    // 2. Property Viewing & Inspection Bookings (server-side categorySlug filter)
    try {
      final bookingsRepo = _ref.read(bookingsRepositoryProvider);
      if (bookingsRepo.isBackendSupported) {
        final bookings = bookingsRepo is BookingsRepositoryImpl
            ? await bookingsRepo.getBookings(
                role: 'requester',
                categorySlug: scope.categorySlug,
                page: 1,
                limit: _pageSize,
              )
            : await bookingsRepo.getBookings();
        succeededSources++;
        if (bookings.length >= _pageSize) anySourceHasMore = true;
        for (final booking in bookings) {
          if (_matchesBookingScope(booking)) {
            results.add(_mapBooking(booking));
          }
        }
      }
    } catch (e) {
      firstError ??= e;
    }

    // 3. Live Property Viewing Bookings (Real Estate exclusive)
    if (scope.isRealEstate) {
      try {
        final lvRepo = _ref.read(liveViewingsRepositoryProvider);
        final bookedViewings = await lvRepo.getMyBookedViewings(
          page: 1,
          limit: _pageSize,
        );
        succeededSources++;
        if (bookedViewings.length >= _pageSize) anySourceHasMore = true;
        for (final item in bookedViewings) {
          results.add(_mapLiveViewingBooking(item));
        }
      } catch (e) {
        firstError ??= e;
      }
    }

    // 4. Price Quotes & Negotiations (RFQs — server-side categorySlug filter)
    try {
      final rfqRepo = _ref.read(rfqRepositoryProvider);
      if (rfqRepo.isBackendSupported) {
        final rfqs = rfqRepo is RfqRepositoryImpl
            ? await rfqRepo.getMyRfqs(
                scope: 'mine',
                categorySlug: scope.categorySlug,
                page: 1,
                limit: _pageSize,
              )
            : await rfqRepo.getMyRfqs();
        succeededSources++;
        if (rfqs.length >= _pageSize) anySourceHasMore = true;
        for (final rfq in rfqs) {
          results.add(_mapRfq(rfq));
        }
      }
    } catch (e) {
      firstError ??= e;
    }

    // 5. Checkout Orders (included when scope is global or server/item matches scope)
    try {
      final ordersRepo = _ref.read(ordersRepositoryProvider);
      final orders = await ordersRepo.getScopedOrders(
        categorySlug: scope.categorySlug,
      );
      succeededSources++;
      for (final order in orders) {
        if (_matchesOrderScope(order)) {
          results.add(_mapOrder(order));
        }
      }
    } catch (e) {
      firstError ??= e;
    }

    if (!mounted) return;

    if (succeededSources == 0 && firstError != null) {
      state = state.copyWith(isLoading: false, error: firstError);
      return;
    }

    results.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    state = state.copyWith(
      records: _dedupe(results),
      isLoading: false,
      currentPage: 1,
      hasMore: anySourceHasMore,
      clearError: true,
    );
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    final nextPage = state.currentPage + 1;
    final appended = <RealEstateOrderRecord>[];
    bool anyMore = false;

    try {
      final bookingsRepo = _ref.read(bookingsRepositoryProvider);
      if (bookingsRepo is BookingsRepositoryImpl &&
          bookingsRepo.isBackendSupported) {
        final moreBookings = await bookingsRepo.getBookings(
          role: 'requester',
          categorySlug: scope.categorySlug,
          page: nextPage,
          limit: _pageSize,
        );
        if (moreBookings.length >= _pageSize) anyMore = true;
        for (final b in moreBookings) {
          if (_matchesBookingScope(b)) appended.add(_mapBooking(b));
        }
      }
    } catch (_) {}

    if (scope.isRealEstate) {
      try {
        final lvRepo = _ref.read(liveViewingsRepositoryProvider);
        final moreViewings = await lvRepo.getMyBookedViewings(
          page: nextPage,
          limit: _pageSize,
        );
        if (moreViewings.length >= _pageSize) anyMore = true;
        for (final v in moreViewings) {
          appended.add(_mapLiveViewingBooking(v));
        }
      } catch (_) {}
    }

    try {
      final rfqRepo = _ref.read(rfqRepositoryProvider);
      if (rfqRepo is RfqRepositoryImpl && rfqRepo.isBackendSupported) {
        final moreRfqs = await rfqRepo.getMyRfqs(
          scope: 'mine',
          categorySlug: scope.categorySlug,
          page: nextPage,
          limit: _pageSize,
        );
        if (moreRfqs.length >= _pageSize) anyMore = true;
        for (final r in moreRfqs) {
          appended.add(_mapRfq(r));
        }
      }
    } catch (_) {}

    if (!mounted) return;
    final merged = _dedupe([...state.records, ...appended])
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    state = state.copyWith(
      records: merged,
      isLoadingMore: false,
      currentPage: nextPage,
      hasMore: anyMore,
    );
  }

  Future<void> cancelRecord(
    RealEstateOrderRecord record, {
    String? reason,
  }) async {
    if (state.mutatingIds.contains(record.id)) return;
    state = state.copyWith(mutatingIds: {...state.mutatingIds, record.id});
    try {
      switch (record.source) {
        case RealEstateRecordSource.purchaseRequest:
          await _ref
              .read(purchaseRequestsRepositoryProvider)
              .cancelRequest(requestId: record.id, reason: reason);
          break;
        case RealEstateRecordSource.booking:
          await _ref
              .read(bookingsRepositoryProvider)
              .cancelBooking(record.id);
          break;
        case RealEstateRecordSource.liveViewing:
          final vId = record.viewingId ?? record.id;
          await _ref
              .read(liveViewingsRepositoryProvider)
              .cancelBooking(vId, reason: reason);
          break;
        case RealEstateRecordSource.order:
          await _ref
              .read(ordersRepositoryProvider)
              .requestCancellation(
                orderId: record.id,
                reason: reason ?? 'Cancelled by buyer',
              );
          break;
        case RealEstateRecordSource.rfq:
          break;
      }
      await loadInitial(silent: true);
    } finally {
      if (mounted) {
        final next = Set<String>.from(state.mutatingIds)..remove(record.id);
        state = state.copyWith(mutatingIds: next);
      }
    }
  }

  Future<void> respondToQuotation(
    RealEstateOrderRecord record, {
    required bool accept,
  }) async {
    final rfqId = record.rfqId;
    final quotationId = record.actionableQuotationId;
    if (rfqId == null || quotationId == null) return;
    if (state.mutatingIds.contains(record.id)) return;

    state = state.copyWith(mutatingIds: {...state.mutatingIds, record.id});
    try {
      final rfqRepo = _ref.read(rfqRepositoryProvider);
      if (accept) {
        await rfqRepo.acceptQuotation(rfqId, quotationId);
      } else {
        await rfqRepo.rejectQuotation(rfqId, quotationId);
      }
      await loadInitial(silent: true);
    } finally {
      if (mounted) {
        final next = Set<String>.from(state.mutatingIds)..remove(record.id);
        state = state.copyWith(mutatingIds: next);
      }
    }
  }

  bool _matchesPurchaseRequestScope(PurchaseRequestEntity req) {
    if (scope.isGlobal) return true;
    final hasCategory =
        (req.listingCategorySlug != null &&
            req.listingCategorySlug!.isNotEmpty) ||
        (req.listingParentCategorySlug != null &&
            req.listingParentCategorySlug!.isNotEmpty);
    if (hasCategory) {
      return scope.matchesCategorySlug(
        req.listingCategorySlug,
        parentSlug: req.listingParentCategorySlug,
      );
    }
    // When backend omits category metadata on /purchase-requests/my,
    // infer conservatively for Real Estate from listing title keywords.
    if (scope.isRealEstate) {
      final title = (req.listingTitle ?? '').toLowerCase();
      const nonRealEstateKeywords = [
        'سيارة',
        'سياره',
        'عربية',
        'حديد',
        'أسمنت',
        'غسالة',
        'ثلاجة',
        'ساعة',
      ];
      if (nonRealEstateKeywords.any(title.contains)) return false;
      return true;
    }
    return false;
  }

  bool _matchesBookingScope(BookingEntity booking) {
    if (scope.isGlobal) return true;
    if (scope.isRealEstate) {
      return booking.category == BookingCategory.realEstate;
    }
    if (scope == CategoryScope.cars) {
      return booking.category == BookingCategory.carsMaintenance;
    }
    if (scope == CategoryScope.services) {
      return booking.category == BookingCategory.servicesEngineering;
    }
    return false;
  }

  bool _matchesOrderScope(OrderEntity order) {
    if (scope.isGlobal) return true;
    // Standard checkout orders belong to e-commerce products unless explicitly
    // tagged as real estate in title/metadata.
    if (!scope.isRealEstate) return false;
    return order.items.any((item) {
      final t = item.titleSnapshot.toLowerCase();
      return t.contains('شقة') ||
          t.contains('فيلا') ||
          t.contains('أرض') ||
          t.contains('عقار') ||
          t.contains('محل') ||
          t.contains('وحدة') ||
          t.contains('apartment') ||
          t.contains('villa') ||
          t.contains('property');
    });
  }

  RealEstateOrderRecord _mapPurchaseRequest(PurchaseRequestEntity req) {
    final kind = (req.listingKind ?? '').toLowerCase();
    final slug = (req.listingCategorySlug ?? '').toLowerCase();
    final notes = (req.buyerNotes ?? '').toLowerCase();
    final title = (req.listingTitle ?? '').toLowerCase();

    final RealEstateTransactionType txType;
    if (kind == 'rent' ||
        slug.contains('rent') ||
        title.contains('إيجار') ||
        notes.contains('إيجار') ||
        notes.contains('rent')) {
      txType = RealEstateTransactionType.rental;
    } else if (notes.contains('حجز') ||
        notes.contains('reserv') ||
        title.contains('حجز')) {
      txType = RealEstateTransactionType.reservation;
    } else {
      txType = RealEstateTransactionType.purchase;
    }

    return RealEstateOrderRecord(
      id: req.id,
      referenceNumber: req.reference.isNotEmpty
          ? req.reference
          : '#${req.id.substring(0, req.id.length.clamp(0, 8)).toUpperCase()}',
      title: req.listingTitle?.isNotEmpty == true
          ? req.listingTitle!
          : 'طلب عقاري',
      imageUrl: req.listingImageUrl,
      sellerName: req.sellerAccountName ?? '',
      listingId: req.listingId,
      source: RealEstateRecordSource.purchaseRequest,
      transactionType: txType,
      isCompleted: req.status == PurchaseRequestStatus.completed,
      isCancelled:
          req.status == PurchaseRequestStatus.cancelled ||
          req.status == PurchaseRequestStatus.rejected,
      statusLabelAr: req.status.label(true),
      statusLabelEn: req.status.label(false),
      statusColor: req.status.color(),
      amount: req.totalAmount > 0 ? req.totalAmount : null,
      currency: req.currency,
      createdAt: req.createdAt,
      updatedAt:
          req.updatedAt ??
          req.completedAt ??
          req.confirmedAt ??
          req.cancelledAt ??
          req.rejectedAt,
      canCancel: req.status.canBuyerCancel,
      notes: req.buyerNotes,
    );
  }

  RealEstateOrderRecord _mapBooking(BookingEntity b) {
    final (ar, en, color) = switch (b.status) {
      BookingStatus.pending => (
        'قيد الانتظار',
        'Pending',
        const Color(0xFFD97706),
      ),
      BookingStatus.confirmed => (
        'مؤكدة',
        'Confirmed',
        const Color(0xFF0284C7),
      ),
      BookingStatus.completed => (
        'مكتملة',
        'Completed',
        const Color(0xFF16A34A),
      ),
      BookingStatus.cancelled => (
        'ملغاة',
        'Cancelled',
        const Color(0xFF6B7280),
      ),
      BookingStatus.rejected => (
        'مرفوضة',
        'Rejected',
        const Color(0xFFDC2626),
      ),
      BookingStatus.unknown => (
        b.rawStatus,
        b.rawStatus,
        const Color(0xFF64748B),
      ),
    };

    return RealEstateOrderRecord(
      id: b.id,
      referenceNumber: b.referenceCode?.isNotEmpty == true
          ? b.referenceCode!
          : '#${b.id.substring(0, b.id.length.clamp(0, 8)).toUpperCase()}',
      title: b.title,
      imageUrl: b.imageUrl,
      sellerName: b.providerName,
      listingId: b.listingId,
      source: RealEstateRecordSource.booking,
      transactionType: RealEstateTransactionType.viewing,
      isCompleted: b.status == BookingStatus.completed,
      isCancelled:
          b.status == BookingStatus.cancelled ||
          b.status == BookingStatus.rejected,
      statusLabelAr: ar,
      statusLabelEn: en,
      statusColor: color,
      amount: b.price,
      currency: b.currency,
      createdAt: b.bookingDate ?? DateTime.now(),
      updatedAt: b.bookingDate,
      canCancel: b.canCancel,
      notes: b.notes,
    );
  }

  RealEstateOrderRecord _mapLiveViewingBooking(MyBookedViewingItem item) {
    final v = item.viewing;
    final st = item.status.name.toUpperCase();
    final isCancelled = st.contains('CANCEL') || st.contains('REJECT');
    final isCompleted = st.contains('COMPLET') || st.contains('ATTEND');
    final (ar, en, color) = isCompleted
        ? ('مكتملة', 'Completed', const Color(0xFF16A34A))
        : isCancelled
        ? ('ملغاة', 'Cancelled', const Color(0xFF6B7280))
        : ('معاينة محجوزة', 'Booked Viewing', const Color(0xFF0284C7));

    return RealEstateOrderRecord(
      id: 'lv_${item.id}',
      referenceNumber:
          'LV-${item.id.substring(0, item.id.length.clamp(0, 6)).toUpperCase()}',
      title: v.title,
      imageUrl: v.property.primaryImageUrl,
      sellerName: v.seller.name,
      listingId: v.property.id,
      viewingId: v.id,
      source: RealEstateRecordSource.liveViewing,
      transactionType: RealEstateTransactionType.viewing,
      isCompleted: isCompleted,
      isCancelled: isCancelled,
      statusLabelAr: ar,
      statusLabelEn: en,
      statusColor: color,
      amount: v.property.price,
      currency: v.property.currency,
      createdAt: item.bookedAt,
      updatedAt: v.startsAt,
      canCancel: !isCancelled && !isCompleted,
      notes: item.notes,
    );
  }

  RealEstateOrderRecord _mapRfq(RfqRequestEntity rfq) {
    final actionable = rfq.quotations
        .where((q) => q.canAccept || q.canReject)
        .firstOrNull;
    final bestQuote = rfq.quotations.firstOrNull;

    final (ar, en, color) = switch (rfq.status) {
      RfqStatus.quoted => ('تم استلام عرض', 'Quoted', const Color(0xFF0284C7)),
      RfqStatus.accepted => ('مقبول', 'Accepted', const Color(0xFF16A34A)),
      RfqStatus.rejected => ('مرفوض', 'Rejected', const Color(0xFFDC2626)),
      RfqStatus.closed => ('مغلق', 'Closed', const Color(0xFF6B7280)),
      _ => ('قيد المراجعة', 'In Review', const Color(0xFFD97706)),
    };

    return RealEstateOrderRecord(
      id: rfq.id,
      referenceNumber: rfq.referenceNumber.isNotEmpty
          ? rfq.referenceNumber
          : '#${rfq.id.substring(0, rfq.id.length.clamp(0, 8)).toUpperCase()}',
      title: rfq.title,
      sellerName: bestQuote?.supplierName ?? rfq.deliveryLocation,
      source: RealEstateRecordSource.rfq,
      transactionType: RealEstateTransactionType.quotation,
      isCompleted: rfq.status == RfqStatus.accepted,
      isCancelled:
          rfq.status == RfqStatus.rejected || rfq.status == RfqStatus.closed,
      statusLabelAr: ar,
      statusLabelEn: en,
      statusColor: color,
      amount: bestQuote?.totalPrice,
      currency: bestQuote?.currency ?? 'EGP',
      createdAt: rfq.submittedAt,
      updatedAt: rfq.updatedAt,
      rfqId: rfq.id,
      actionableQuotationId: actionable?.id,
      notes: rfq.projectDescription,
    );
  }

  RealEstateOrderRecord _mapOrder(OrderEntity order) {
    final firstItem = order.items.firstOrNull;
    final amount = double.tryParse(order.totalAmount);
    final st = order.status.toUpperCase();
    final isCompleted = st == 'COMPLETED' || st == 'DELIVERED';
    final isCancelled = st == 'CANCELLED' || st == 'REFUNDED';

    final (ar, en, color) = isCompleted
        ? ('مكتمل', 'Completed', const Color(0xFF16A34A))
        : isCancelled
        ? ('ملغي', 'Cancelled', const Color(0xFF6B7280))
        : ('قيد المعالجة', 'In Progress', const Color(0xFFD97706));

    return RealEstateOrderRecord(
      id: order.id,
      referenceNumber: order.orderNumber.isNotEmpty
          ? order.orderNumber
          : '#${order.id.substring(0, order.id.length.clamp(0, 8)).toUpperCase()}',
      title: firstItem?.titleSnapshot ?? 'طلب عقاري',
      sellerName: '',
      listingId: firstItem?.listingId,
      source: RealEstateRecordSource.order,
      transactionType: RealEstateTransactionType.purchase,
      isCompleted: isCompleted,
      isCancelled: isCancelled,
      statusLabelAr: ar,
      statusLabelEn: en,
      statusColor: color,
      amount: amount,
      currency: order.currency,
      paymentStatus: order.paymentStatus,
      createdAt: order.createdAt ?? DateTime.now(),
      updatedAt: order.createdAt,
      canCancel: order.canBuyerRequestCancellation,
    );
  }

  List<RealEstateOrderRecord> _dedupe(List<RealEstateOrderRecord> items) {
    final seen = <String>{};
    return items
        .where((item) => seen.add('${item.source.name}:${item.id}'))
        .toList();
  }
}

/// Isolated Category-Scoped Orders provider (zero cache mixing across sections).
final scopedRealEstateOrdersProvider = StateNotifierProvider.family<
    ScopedRealEstateOrdersNotifier, RealEstateOrdersState, CategoryScope>(
  (ref, scope) {
    final sessionKey = ref.watch(
      sessionProvider.select((s) => (s.isAuthenticated, s.userId)),
    );
    return ScopedRealEstateOrdersNotifier(
      ref,
      scope,
      autoLoad: sessionKey.$1,
    );
  },
);
