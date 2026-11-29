import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/membership/data/repositories/membership_repository.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';

final membershipRepositoryProvider = Provider<MembershipRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  return MembershipRepositoryImpl(api);
});

final mySectionMembershipsProvider =
    FutureProvider<MySectionMembershipsSnapshot>((ref) async {
  final session = ref.watch(sessionProvider);
  if (!session.isAuthenticated) {
    return const MySectionMembershipsSnapshot();
  }
  return ref.read(membershipRepositoryProvider).getMySectionMemberships();
});

final sectionMembershipBySlugProvider =
    Provider.family<SectionMembershipItemEntity?, String>((ref, sectionSlug) {
  final normalized = MapCategoryRegistry.normalizeSlug(sectionSlug);
  final snapshot = ref.watch(mySectionMembershipsProvider).valueOrNull;
  return snapshot?.bySlug(normalized);
});

final sectionOnboardingConfigProvider = FutureProvider.family<
    SectionOnboardingConfigEntity, String>((ref, sectionSlug) async {
  final normalized = MapCategoryRegistry.normalizeSlug(sectionSlug);
  return ref
      .read(membershipRepositoryProvider)
      .getSectionOnboardingConfig(normalized);
});

class MembershipActionState {
  final bool isBusy;
  final String? error;
  final MembershipApplicationEntity? activeApplication;

  const MembershipActionState({
    this.isBusy = false,
    this.error,
    this.activeApplication,
  });

  MembershipActionState copyWith({
    bool? isBusy,
    String? error,
    bool clearError = false,
    MembershipApplicationEntity? activeApplication,
  }) {
    return MembershipActionState(
      isBusy: isBusy ?? this.isBusy,
      error: clearError ? null : (error ?? this.error),
      activeApplication: activeApplication ?? this.activeApplication,
    );
  }
}

class MembershipActionController extends StateNotifier<MembershipActionState> {
  final Ref _ref;

  MembershipActionController(this._ref) : super(const MembershipActionState());

  Future<MembershipApplicationEntity?> saveOrCreateDraft({
    required String sectionSlug,
    required String activityTypeId,
    required Map<String, dynamic> applicationData,
    String? existingApplicationId,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final repo = _ref.read(membershipRepositoryProvider);
      final app = existingApplicationId != null
          ? await repo.updateApplication(
              applicationId: existingApplicationId,
              activityTypeId: activityTypeId,
              applicationData: applicationData,
            )
          : await repo.createApplication(
              sectionSlug: sectionSlug,
              activityTypeId: activityTypeId,
              applicationData: applicationData,
            );
      state = state.copyWith(isBusy: false, activeApplication: app);
      _ref.invalidate(mySectionMembershipsProvider);
      return app;
    } catch (e) {
      state = state.copyWith(isBusy: false, error: e.toString());
      return null;
    }
  }

  Future<MembershipDocumentEntity?> attachDocument({
    required String applicationId,
    required String documentType,
    required String originalFileName,
    required String mimeType,
    required int fileSizeBytes,
    required String fileUrl,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final doc = await _ref.read(membershipRepositoryProvider).uploadDocument(
            applicationId: applicationId,
            documentType: documentType,
            originalFileName: originalFileName,
            mimeType: mimeType,
            fileSizeBytes: fileSizeBytes,
            fileUrl: fileUrl,
          );
      state = state.copyWith(isBusy: false);
      _ref.invalidate(mySectionMembershipsProvider);
      return doc;
    } catch (e) {
      state = state.copyWith(isBusy: false, error: e.toString());
      return null;
    }
  }

  Future<MembershipApplicationEntity?> submit({
    required String applicationId,
    bool isResubmit = false,
    Map<String, dynamic> applicationData = const {},
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final repo = _ref.read(membershipRepositoryProvider);
      final app = isResubmit
          ? await repo.resubmitApplication(
              applicationId: applicationId,
              applicationData: applicationData,
            )
          : await repo.submitApplication(applicationId);
      state = state.copyWith(isBusy: false, activeApplication: app);
      _ref.invalidate(mySectionMembershipsProvider);
      _ref.invalidate(myAccountsProvider);
      return app;
    } catch (e) {
      state = state.copyWith(isBusy: false, error: e.toString());
      return null;
    }
  }
}

final membershipActionControllerProvider =
    StateNotifierProvider<MembershipActionController, MembershipActionState>(
  (ref) => MembershipActionController(ref),
);
