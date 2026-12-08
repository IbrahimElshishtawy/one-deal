import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/features/media/presentation/providers/media_upload_provider.dart';
import 'package:market_space/features/media/presentation/widgets/media_picker_upload_section.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_states_widgets.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Full-screen Seller Edit Listing page backed by `GET /seller-center/listings/:id`
/// and `PATCH /listings/:id`.
///
/// - Loads current listing fields and existing photos.
/// - Preserves existing photos and lets the seller remove old ones or upload new ones.
/// - Validates all inputs before sending to the backend.
/// - Resets `mediaUploadProvider` on init and dispose to prevent cross-session leaks.
class SellerEditListingPage extends ConsumerStatefulWidget {
  final String listingId;
  final bool submitAfterSave;

  const SellerEditListingPage({
    super.key,
    required this.listingId,
    this.submitAfterSave = false,
  });

  @override
  ConsumerState<SellerEditListingPage> createState() =>
      _SellerEditListingPageState();
}

class _SellerEditListingPageState extends ConsumerState<SellerEditListingPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _govCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();

  bool _initialized = false;
  bool _isSaving = false;
  List<SellerListingMediaItem> _existingImages = [];
  bool _mediaTouched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(mediaUploadProvider.notifier).reset();
      }
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    _cityCtrl.dispose();
    _govCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  void _populateOnce(SellerListingDetailEntity detail) {
    if (_initialized) return;
    _initialized = true;
    final ad = detail.listing;
    _titleCtrl.text = ad.title;
    _priceCtrl.text = ad.price == ad.price.roundToDouble()
        ? ad.price.toInt().toString()
        : ad.price.toStringAsFixed(2);
    _descCtrl.text = ad.description ?? '';
    _cityCtrl.text = ad.cityName ?? '';
    _govCtrl.text = ad.governorateName ?? '';
    _qtyCtrl.text = '${detail.availableQuantity}';
    _existingImages = detail.media
        .where((m) => m.mediaType == 'image' && m.storageKey.isNotEmpty)
        .toList();
  }

  Future<void> _save(
    SellerListingDetailEntity detail, {
    required bool resubmit,
  }) async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final uploadState = ref.read(mediaUploadProvider);

    if (uploadState.images.isNotEmpty && !uploadState.allDone) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'يرجى الانتظار حتى يكتمل رفع الصور الجديدة'
                : 'Please wait until new photos finish uploading',
          ),
          backgroundColor: DealOneTokens.amber,
        ),
      );
      return;
    }

    final newKeys = uploadState.confirmedImageStorageKeys;
    final combinedMediaKeys = (_mediaTouched || newKeys.isNotEmpty)
        ? [
            ..._existingImages.map((m) => m.storageKey),
            ...newKeys,
          ]
        : null;

    setState(() => _isSaving = true);
    try {
      await ref.read(myAdsControllerProvider.notifier).updateListingDetails(
            widget.listingId,
            title: _titleCtrl.text.trim(),
            description: _descCtrl.text.trim(),
            price: double.parse(_priceCtrl.text.trim()),
            city: _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
            governorate:
                _govCtrl.text.trim().isEmpty ? null : _govCtrl.text.trim(),
            availableQuantity: int.tryParse(_qtyCtrl.text.trim()),
            mediaKeys: combinedMediaKeys,
            resubmitAfterEdit: resubmit,
          );

      ref.read(mediaUploadProvider.notifier).reset();
      ref.invalidate(sellerListingDetailProvider(widget.listingId));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            resubmit
                ? (isArabic
                    ? 'تم حفظ التعديلات وإرسال المنشور للمراجعة'
                    : 'Changes saved and submitted for review')
                : (isArabic ? 'تم حفظ التعديلات بنجاح' : 'Changes saved'),
          ),
          backgroundColor: DealOneTokens.successGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop(true);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ErrorPresenter.present(err, isArabic: isArabic).message,
          ),
          backgroundColor: DealOneTokens.dangerRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final asyncDetail = ref.watch(sellerListingDetailProvider(widget.listingId));

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        title: Text(isArabic ? 'تعديل المنشور' : 'Edit Listing'),
      ),
      body: asyncDetail.when(
        loading: () => const ListingLoadingWidget(itemCount: 2),
        error: (err, _) => ListingErrorWidget(
          message: ErrorPresenter.present(err, isArabic: isArabic).message,
          onRetry: () =>
              ref.invalidate(sellerListingDetailProvider(widget.listingId)),
        ),
        data: (detail) {
          _populateOnce(detail);
          final ad = detail.listing;
          final canResubmit = ad.isDraft || ad.isRejected;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                if (ad.isPublished)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: DealOneTokens.amber.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: DealOneTokens.amber.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: DealOneTokens.amber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isArabic
                                ? 'تعديل منشور نشط سيعيده تلقائياً للمراجعة من الإدارة قبل إعادة ظهوره للعامة.'
                                : 'Editing a published listing automatically sends it back for admin review before going public again.',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                TextFormField(
                  controller: _titleCtrl,
                  maxLength: 180,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'عنوان المنشور' : 'Listing Title',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: DealOneTokens.cardSurfaceOf(context),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length < 10) {
                      return isArabic
                          ? 'العنوان يجب أن يكون 10 أحرف على الأقل'
                          : 'Title must be at least 10 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: isArabic
                              ? 'السعر (${ad.currency})'
                              : 'Price (${ad.currency})',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: DealOneTokens.cardSurfaceOf(context),
                        ),
                        validator: (v) {
                          final p = double.tryParse((v ?? '').trim());
                          if (p == null || p < 0) {
                            return isArabic
                                ? 'أدخل سعراً صحيحاً'
                                : 'Enter a valid price';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'الكمية' : 'Quantity',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: DealOneTokens.cardSurfaceOf(context),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return null;
                          final q = int.tryParse(v.trim());
                          if (q == null || q < 0) {
                            return isArabic ? 'غير صالح' : 'Invalid';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 5,
                  maxLength: 4000,
                  decoration: InputDecoration(
                    labelText: isArabic ? 'الوصف' : 'Description',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: DealOneTokens.cardSurfaceOf(context),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length < 20) {
                      return isArabic
                          ? 'الوصف يجب أن يكون 20 حرفاً على الأقل'
                          : 'Description must be at least 20 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _govCtrl,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'المحافظة' : 'Governorate',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: DealOneTokens.cardSurfaceOf(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _cityCtrl,
                        decoration: InputDecoration(
                          labelText: isArabic ? 'المدينة / المنطقة' : 'City',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: DealOneTokens.cardSurfaceOf(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  isArabic
                      ? 'الصور الحالية (${_existingImages.length})'
                      : 'Current Photos (${_existingImages.length})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (_existingImages.isEmpty)
                  Text(
                    isArabic
                        ? 'لا توجد صور حالية محفوظة.'
                        : 'No existing photos retained.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  )
                else
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _existingImages.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final img = _existingImages[index];
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: AppNetworkImage(
                                imageUrl: img.publicUrl,
                                width: 92,
                                height: 92,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    _existingImages.removeAt(index);
                                    _mediaTouched = true;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.black87,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  isArabic ? 'إضافة صور جديدة' : 'Add New Photos',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const MediaPickerUploadSection(),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => _save(detail, resubmit: false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                isArabic ? 'حفظ التعديلات' : 'Save Changes',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    if (canResubmit) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: _isSaving
                              ? null
                              : () => _save(detail, resubmit: true),
                          style: FilledButton.styleFrom(
                            backgroundColor: DealOneTokens.navy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            isArabic ? 'حفظ وإرسال للمراجعة' : 'Save & Submit',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
