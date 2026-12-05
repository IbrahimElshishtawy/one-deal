import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/accounts/domain/entities/user_profile_entity.dart';
import 'package:market_space/features/accounts/presentation/providers/user_profile_providers.dart';
import 'package:market_space/features/accounts/presentation/widgets/account_verification_summary_card.dart';
import 'package:market_space/features/accounts/presentation/widgets/edit_account_avatar_section.dart';
import 'package:market_space/features/accounts/presentation/widgets/edit_account_form_card.dart';
import 'package:market_space/features/locations/domain/entities/location_entity.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/media/presentation/providers/media_providers.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';

/// Personal Information page connected to `GET /users/me`, `PUT /users/me`,
/// `POST /media/images/upload-url`, and `POST /auth/email/verification/request`.
class EditAccountPage extends ConsumerStatefulWidget {
  const EditAccountPage({super.key});

  @override
  ConsumerState<EditAccountPage> createState() => _EditAccountPageState();
}

class _EditAccountPageState extends ConsumerState<EditAccountPage> {
  static const int _maxAvatarBytes = 5 * 1024 * 1024; // 5 MB

  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _imagePicker = ImagePicker();

  bool _initialized = false;
  bool _isUploadingAvatar = false;
  bool _isSendingEmailVerification = false;
  String? _initialEmail;
  String? _avatarUrl;
  Uint8List? _avatarPreviewBytes;
  GovernorateEntity? _selectedGovernorate;
  CityEntity? _selectedCity;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _hydrateFromProfile(UserProfileEntity profile) {
    if (_initialized) return;
    _initialized = true;
    _fullNameController.text = profile.fullName;
    _initialEmail = (profile.email ?? '').trim();
    _emailController.text = _initialEmail!;
    _avatarUrl = profile.avatarUrl;
    _selectedGovernorate = ref.read(selectedGovernorateProvider);
    _selectedCity = ref.read(selectedCityProvider);
  }

  String _resolveMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _showAvatarPickerSheet() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: DealOneTokens.cardSurfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(
                  isArabic ? 'اختيار من المعرض' : 'Choose from Gallery',
                ),
                onTap: () => Navigator.of(ctx).pop('gallery'),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text(isArabic ? 'التقاط صورة' : 'Take a Photo'),
                onTap: () => Navigator.of(ctx).pop('camera'),
              ),
              if (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: DealOneTokens.dangerRed,
                  ),
                  title: Text(
                    isArabic ? 'إزالة الصورة الحالية' : 'Remove Current Photo',
                    style: const TextStyle(color: DealOneTokens.dangerRed),
                  ),
                  onTap: () => Navigator.of(ctx).pop('remove'),
                ),
            ],
          ),
        ),
      ),
    );

    if (choice == null || !mounted) return;
    if (choice == 'remove') {
      setState(() {
        _avatarUrl = '';
        _avatarPreviewBytes = null;
      });
      return;
    }

    final source = choice == 'camera'
        ? ImageSource.camera
        : ImageSource.gallery;
    await _pickAndUploadAvatar(source);
  }

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.length > _maxAvatarBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: DealOneTokens.dangerRed,
            content: Text(
              isArabic
                  ? 'حجم الصورة يتجاوز 5 ميجابايت. يرجى اختيار صورة أصغر.'
                  : 'Image exceeds 5 MB limit. Please choose a smaller image.',
            ),
          ),
        );
        return;
      }

      final contentType = _resolveMimeType(picked.path);
      setState(() {
        _avatarPreviewBytes = bytes;
        _isUploadingAvatar = true;
      });

      final mediaRepo = ref.read(mediaRepositoryProvider);
      final targets = await mediaRepo.requestUploadUrls([contentType]);
      if (targets.isEmpty) {
        throw Exception('Upload target unavailable');
      }
      final target = targets.first;
      await mediaRepo.uploadBinary(target.uploadUrl, bytes, contentType);

      if (!mounted) return;
      setState(() {
        _avatarUrl = target.publicUrl;
        _isUploadingAvatar = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم رفع الصورة بنجاح. اضغط حفظ التعديلات للتأكيد.'
                : 'Photo uploaded. Tap Save Changes to apply.',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _isUploadingAvatar = false;
        _avatarPreviewBytes = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
        ),
      );
    }
  }

  Future<void> _sendEmailVerification(String email) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    setState(() => _isSendingEmailVerification = true);
    try {
      await ref
          .read(userSettingsRepositoryProvider)
          .requestEmailVerification(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تم إرسال رابط تأكيد البريد الإلكتروني إلى $email'
                : 'Verification link sent to $email',
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: DealOneTokens.dangerRed,
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSendingEmailVerification = false);
      }
    }
  }

  Future<void> _saveChanges() async {
    if (_isUploadingAvatar) return;
    if (!_formKey.currentState!.validate()) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final langCode = Localizations.localeOf(context).languageCode;

    final ok = await ref
        .read(editProfileControllerProvider.notifier)
        .submit(
          UpdateUserProfileInput(
            fullName: _fullNameController.text.trim(),
            avatarUrl: _avatarUrl,
            preferredLanguage: langCode,
            governorateId: _selectedGovernorate?.id,
            cityId: _selectedCity?.id,
          ),
        );

    if (!mounted || !ok) return;

    ref.read(selectedGovernorateProvider.notifier).state = _selectedGovernorate;
    ref.read(selectedCityProvider.notifier).state = _selectedCity;

    // Handle email link/change via official verification flow
    final newEmail = _emailController.text.trim();
    bool emailVerificationSent = false;
    if (newEmail.isNotEmpty && newEmail != (_initialEmail ?? '')) {
      try {
        await ref
            .read(userSettingsRepositoryProvider)
            .requestEmailVerification(newEmail);
        emailVerificationSent = true;
      } catch (err) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: DealOneTokens.dangerRed,
            content: Text(
              ErrorPresenter.present(err, isArabic: isArabic).message,
            ),
          ),
        );
      }
    }

    ref.invalidate(userProfileProvider);
    ref.invalidate(userSettingsProvider);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          emailVerificationSent
              ? (isArabic
                    ? 'تم حفظ البيانات وإرسال رابط تأكيد البريد الإلكتروني.'
                    : 'Profile saved and email verification link sent.')
              : (isArabic
                    ? 'تم حفظ التعديلات بنجاح'
                    : 'Personal information updated successfully'),
        ),
      ),
    );
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      GoRouter.maybeOf(context)?.go(RouteNames.profile);
    }
  }

  void _navigateBackOrProfile() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).maybePop();
    } else {
      GoRouter.maybeOf(context)?.go(RouteNames.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final profileAsync = ref.watch(userProfileProvider);
    final governoratesAsync = ref.watch(governoratesProvider);
    final editState = ref.watch(editProfileControllerProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      body: SafeArea(
        child: Column(
          children: [
            DealOneSubPageHeader(
              title: isArabic ? 'البيانات الشخصية' : 'Personal Information',
              onBack: _navigateBackOrProfile,
            ),
            Expanded(
              child: profileAsync.when(
                loading: () =>
                    const DealOneLoadingList(itemCount: 3, itemHeight: 120),
                error: (err, _) => DealOneErrorStateView(
                  error: err,
                  onRetry: () => ref.invalidate(userProfileProvider),
                ),
                data: (profile) {
                  _hydrateFromProfile(profile);
                  final governorates =
                      governoratesAsync.valueOrNull ?? const [];

                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      AppSpacing.sm,
                      hPad,
                      AppSpacing.xxl,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              EditAccountAvatarSection(
                                fullName: _fullNameController.text.isNotEmpty
                                    ? _fullNameController.text
                                    : profile.fullName,
                                avatarUrl: _avatarUrl,
                                previewBytes: _avatarPreviewBytes,
                                isUploading: _isUploadingAvatar,
                                onChangeAvatarTap: _showAvatarPickerSheet,
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              EditAccountFormCard(
                                fullNameController: _fullNameController,
                                emailController: _emailController,
                                phoneNumber: profile.phone,
                                isPhoneVerified: profile.isPhoneVerified,
                                governorates: governorates,
                                selectedGovernorate: _selectedGovernorate,
                                selectedCity: _selectedCity,
                                fieldErrors: editState.fieldErrors,
                                onGovernorateChanged: (gov) {
                                  setState(() {
                                    _selectedGovernorate = gov;
                                    _selectedCity =
                                        (gov != null && gov.cities.isNotEmpty)
                                        ? gov.cities.first
                                        : null;
                                  });
                                },
                                onCityChanged: (city) {
                                  setState(() => _selectedCity = city);
                                },
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              AccountVerificationSummaryCard(
                                profile: profile,
                                isSendingEmailVerification:
                                    _isSendingEmailVerification,
                                onVerifyEmailTap:
                                    profile.email != null &&
                                        profile.email!.isNotEmpty
                                    ? () =>
                                          _sendEmailVerification(profile.email!)
                                    : null,
                              ),
                              const SizedBox(height: AppSpacing.lg),

                              // Encryption notice card
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: DealOneTokens.softTileBgOf(context),
                                  borderRadius: AppRadii.lg,
                                  border: Border.all(
                                    color: DealOneTokens.cardBorderOf(context),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: DealOneTokens.cardSurfaceOf(
                                          context,
                                        ),
                                        borderRadius: AppRadii.md,
                                      ),
                                      child: Icon(
                                        Icons.shield_outlined,
                                        size: 20,
                                        color: DealOneTokens.textPrimaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isArabic ? 'بياناتك الشخصية مشفرة' : 'Your personal data is encrypted',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  DealOneTokens.textPrimaryOf(
                                                    context,
                                                  ),
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            isArabic
                                                ? 'جميع معلومات الاتصال محمية تماماً وتخضع لسياسة الخصوصية وأمان المعاملات الخاصة بـ Deal One.'
                                                : 'All contact details are protected under Deal One privacy and security standards.',
                                            style: TextStyle(
                                              fontSize: 12,
                                              height: 1.45,
                                              color:
                                                  DealOneTokens.textSecondaryOf(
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

                              if (editState.generalError != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: DealOneTokens.dangerSoftBg,
                                    borderRadius: AppRadii.md,
                                  ),
                                  child: Text(
                                    editState.generalError!,
                                    style: const TextStyle(
                                      color: DealOneTokens.dangerRed,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],

                              const SizedBox(height: AppSpacing.xl),

                              // Primary Save Button
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: DealOneTokens.buttonMinHeight,
                                ),
                                child: ElevatedButton.icon(
                                  key: const Key('edit_account_save_button'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: DealOneTokens.navy,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: AppRadii.md,
                                    ),
                                  ),
                                  onPressed:
                                      (editState.isSubmitting ||
                                          _isUploadingAvatar)
                                      ? null
                                      : _saveChanges,
                                  icon: editState.isSubmitting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.save_outlined,
                                          size: 20,
                                        ),
                                  label: Text(
                                    isArabic ? 'حفظ التعديلات' : 'Save Changes',
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),

                              TextButton(
                                onPressed: editState.isSubmitting
                                    ? null
                                    : () => Navigator.of(context).maybePop(),
                                child: Text(
                                  isArabic ? 'إلغاء والتراجع' : 'Cancel',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: DealOneTokens.textPrimaryOf(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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
