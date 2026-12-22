import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/listing_engine/data/repositories/appliances_listing_engine_repository.dart';
import 'package:market_space/features/appliances_decor/listing_engine/domain/models/appliances_listing_engine_models.dart';

final appliancesListingEngineRepositoryProvider =
    Provider<AppliancesListingEngineRepository>((ref) {
      return AppliancesListingEngineRepository(
        apiClient: ref.watch(apiClientProvider),
      );
    });

class AppliancesListingEngineState {
  final int stepIndex;
  final AppliancesListingDraft draft;
  final List<AppliancesSubcategory> subcategories;
  final bool isLoadingSubcategories;
  final String? subcategoriesError;
  final List<AppliancesAttributeField> dynamicFields;
  final bool isLoadingFields;
  final bool isSubmitting;

  const AppliancesListingEngineState({
    this.stepIndex = 0,
    this.draft = const AppliancesListingDraft(),
    this.subcategories = const [],
    this.isLoadingSubcategories = true,
    this.subcategoriesError,
    this.dynamicFields = const [],
    this.isLoadingFields = false,
    this.isSubmitting = false,
  });

  List<AppliancesWizardStepDefinition> get visibleSteps =>
      AppliancesListingValidator.resolveVisibleSteps(draft);

  AppliancesWizardStepDefinition get currentStep =>
      visibleSteps[stepIndex.clamp(0, visibleSteps.length - 1)];

  AppliancesListingEngineState copyWith({
    int? stepIndex,
    AppliancesListingDraft? draft,
    List<AppliancesSubcategory>? subcategories,
    bool? isLoadingSubcategories,
    String? subcategoriesError,
    bool clearSubcategoriesError = false,
    List<AppliancesAttributeField>? dynamicFields,
    bool? isLoadingFields,
    bool? isSubmitting,
  }) {
    return AppliancesListingEngineState(
      stepIndex: stepIndex ?? this.stepIndex,
      draft: draft ?? this.draft,
      subcategories: subcategories ?? this.subcategories,
      isLoadingSubcategories:
          isLoadingSubcategories ?? this.isLoadingSubcategories,
      subcategoriesError: clearSubcategoriesError
          ? null
          : (subcategoriesError ?? this.subcategoriesError),
      dynamicFields: dynamicFields ?? this.dynamicFields,
      isLoadingFields: isLoadingFields ?? this.isLoadingFields,
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}

class AppliancesListingEngineController
    extends StateNotifier<AppliancesListingEngineState> {
  final AppliancesListingEngineRepository _repository;

  AppliancesListingEngineController(this._repository)
    : super(const AppliancesListingEngineState()) {
    loadSubcategories();
  }

  Future<void> loadSubcategories() async {
    state = state.copyWith(
      isLoadingSubcategories: true,
      clearSubcategoriesError: true,
    );
    try {
      final list = await _repository.fetchSubcategories();
      if (!mounted) return;
      state = state.copyWith(
        subcategories: list,
        isLoadingSubcategories: false,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoadingSubcategories: false,
        subcategoriesError: e.toString(),
      );
    }
  }

  Future<void> selectSubcategory(AppliancesSubcategory sub) async {
    state = state.copyWith(
      draft: state.draft.copyWith(
        subcategory: sub,
        dynamicAttributes: const {},
      ),
      isLoadingFields: true,
      dynamicFields: const [],
    );
    try {
      final fields = await _repository.fetchCategoryFields(sub.slug);
      if (!mounted) return;
      state = state.copyWith(dynamicFields: fields, isLoadingFields: false);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingFields: false);
    }
  }

  void updateDraft(AppliancesListingDraft Function(AppliancesListingDraft) fn) {
    state = state.copyWith(draft: fn(state.draft));
  }

  void setDynamicAttribute(String key, dynamic value) {
    final next = Map<String, dynamic>.from(state.draft.dynamicAttributes);
    next[key] = value;
    state = state.copyWith(
      draft: state.draft.copyWith(dynamicAttributes: next),
    );
  }

  void addVariant() {
    state = state.copyWith(
      draft: state.draft.copyWith(
        variants: [...state.draft.variants, const AppliancesVariantDraft()],
      ),
    );
  }

  void updateVariant(int index, AppliancesVariantDraft updated) {
    final list = List<AppliancesVariantDraft>.from(state.draft.variants);
    if (index >= 0 && index < list.length) {
      list[index] = updated;
      state = state.copyWith(draft: state.draft.copyWith(variants: list));
    }
  }

  void removeVariant(int index) {
    final list = List<AppliancesVariantDraft>.from(state.draft.variants);
    if (index >= 0 && index < list.length) {
      list.removeAt(index);
      state = state.copyWith(draft: state.draft.copyWith(variants: list));
    }
  }

  String? tryGoNext({
    required int confirmedImageCount,
    required bool hasPendingUploads,
  }) {
    final err = AppliancesListingValidator.validateStep(
      stepId: state.currentStep.id,
      draft: state.draft,
      dynamicFields: state.dynamicFields,
      confirmedImageCount: confirmedImageCount,
      hasPendingUploads: hasPendingUploads,
    );
    if (err != null) return err;
    if (state.stepIndex < state.visibleSteps.length - 1) {
      state = state.copyWith(stepIndex: state.stepIndex + 1);
    }
    return null;
  }

  void goPrevious() {
    if (state.stepIndex > 0) {
      state = state.copyWith(stepIndex: state.stepIndex - 1);
    }
  }

  Future<void> submit({
    required List<String> mediaKeys,
    String? videoStreamUid,
    required bool saveAsDraft,
  }) async {
    if (state.isSubmitting) return;
    state = state.copyWith(isSubmitting: true);
    try {
      await _repository.submitListing(
        draft: state.draft,
        mediaKeys: mediaKeys,
        videoStreamUid: videoStreamUid,
        saveAsDraft: saveAsDraft,
      );
    } finally {
      if (mounted) state = state.copyWith(isSubmitting: false);
    }
  }
}

final appliancesListingEngineProvider = StateNotifierProvider.autoDispose<
  AppliancesListingEngineController,
  AppliancesListingEngineState
>((ref) {
  return AppliancesListingEngineController(
    ref.watch(appliancesListingEngineRepositoryProvider),
  );
});
