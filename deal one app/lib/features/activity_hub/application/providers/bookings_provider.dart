import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/activity_hub/data/repositories/bookings_repository_impl.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/domain/repositories/bookings_repository.dart';

final bookingsRepositoryProvider = Provider<BookingsRepository>((ref) {
  final session = ref.watch(sessionProvider);
  if (!session.isAuthenticated) {
    return BookingsRepositoryImpl();
  }
  final apiClient = ref.watch(apiClientProvider);
  return BookingsRepositoryImpl(apiClient: apiClient);
});

class BookingsState {
  final AsyncValue<List<BookingEntity>> items;
  final BookingCategory? selectedCategory;
  final bool isBackendSupported;
  final bool isMutating;
  final bool isRefreshing;
  final Object? mutationError;

  const BookingsState({
    this.items = const AsyncValue.loading(),
    this.selectedCategory,
    this.isBackendSupported = false,
    this.isMutating = false,
    this.isRefreshing = false,
    this.mutationError,
  });

  BookingsState copyWith({
    AsyncValue<List<BookingEntity>>? items,
    BookingCategory? selectedCategory,
    bool clearCategory = false,
    bool? isBackendSupported,
    bool? isMutating,
    bool? isRefreshing,
    Object? mutationError,
    bool clearMutationError = false,
  }) {
    return BookingsState(
      items: items ?? this.items,
      selectedCategory: clearCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
      isBackendSupported: isBackendSupported ?? this.isBackendSupported,
      isMutating: isMutating ?? this.isMutating,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      mutationError: clearMutationError
          ? null
          : (mutationError ?? this.mutationError),
    );
  }
}

class BookingsNotifier extends StateNotifier<BookingsState> {
  final BookingsRepository _repository;
  final String role;

  BookingsNotifier(this._repository, {this.role = 'requester'})
    : super(BookingsState(isBackendSupported: _repository.isBackendSupported)) {
    loadBookings();
  }

  Future<void> loadBookings({bool refresh = false}) async {
    if (refresh && state.items.hasValue) {
      state = state.copyWith(isRefreshing: true, clearMutationError: true);
    } else {
      state = state.copyWith(
        items: const AsyncValue.loading(),
        clearMutationError: true,
      );
    }

    try {
      final repo = _repository;
      final list = repo is BookingsRepositoryImpl
          ? await repo.getBookings(role: role)
          : await repo.getBookings();
      state = state.copyWith(
        items: AsyncValue.data(list),
        isRefreshing: false,
      );
    } catch (e, st) {
      state = state.copyWith(
        items: AsyncValue.error(e, st),
        isRefreshing: false,
      );
    }
  }

  void setCategoryFilter(BookingCategory? category) {
    if (category == null) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategory: category);
    }
  }

  Future<BookingEntity?> createBookingAndReturn(
    CreateBookingPayload payload,
  ) async {
    if (state.isMutating) return null;
    state = state.copyWith(isMutating: true, clearMutationError: true);
    try {
      final created = await _repository.createBooking(payload);
      await loadBookings(refresh: true);
      state = state.copyWith(isMutating: false);
      return created;
    } catch (e) {
      state = state.copyWith(isMutating: false, mutationError: e);
      return null;
    }
  }

  Future<bool> createBooking(CreateBookingPayload payload) async {
    final created = await createBookingAndReturn(payload);
    return created != null;
  }

  Future<bool> cancelBooking(String bookingId) async {
    if (state.isMutating) return false;
    state = state.copyWith(isMutating: true, clearMutationError: true);
    try {
      await _repository.cancelBooking(bookingId);
      await loadBookings(refresh: true);
      state = state.copyWith(isMutating: false);
      return true;
    } catch (e) {
      state = state.copyWith(isMutating: false, mutationError: e);
      return false;
    }
  }

  Future<bool> updateBookingStatus(
    String bookingId,
    String status,
  ) async {
    if (state.isMutating) return false;
    state = state.copyWith(isMutating: true, clearMutationError: true);
    try {
      await _repository.updateBookingStatus(bookingId, status);
      await loadBookings(refresh: true);
      state = state.copyWith(isMutating: false);
      return true;
    } catch (e) {
      state = state.copyWith(isMutating: false, mutationError: e);
      rethrow;
    }
  }
}

final bookingsProvider = StateNotifierProvider<BookingsNotifier, BookingsState>(
  (ref) {
    final repo = ref.watch(bookingsRepositoryProvider);
    return BookingsNotifier(repo);
  },
);

/// Provider-side (seller) incoming bookings (`GET /api/v1/bookings?role=provider`).
/// Auto-disposed so it is only fetched when the user switches to Seller mode.
final sellerBookingsProvider =
    StateNotifierProvider.autoDispose<BookingsNotifier, BookingsState>((ref) {
      final repo = ref.watch(bookingsRepositoryProvider);
      return BookingsNotifier(repo, role: 'provider');
    });
