import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Reviews & Ratings Screen (Phase 3).
///
/// Displays Pending Reviews (completed transactions) and Submitted Reviews
/// backed by `/api/v1/engineering-services/reviews` (reusing `ListingReview`).
class EngineeringReviewsPage extends ConsumerStatefulWidget {
  const EngineeringReviewsPage({super.key});

  @override
  ConsumerState<EngineeringReviewsPage> createState() =>
      _EngineeringReviewsPageState();
}

class _EngineeringReviewsPageState extends ConsumerState<EngineeringReviewsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openSubmitReviewDialog(
    PendingEngineeringReviewEntity pending,
    bool isArabic,
  ) async {
    var selectedRating = 5;
    final commentCtrl = TextEditingController();
    var isSubmitting = false;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          backgroundColor: ServicesDarkTokens.surface,
          title: Text(
            isArabic ? 'تقييم الخدمة الهندسية' : 'Rate Engineering Service',
            style: const TextStyle(color: ServicesDarkTokens.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final star = index + 1;
                  return IconButton(
                    key: Key('eng_review_star_$star'),
                    onPressed: () =>
                        setDialogState(() => selectedRating = star),
                    icon: Icon(
                      star <= selectedRating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: ServicesDarkTokens.amber,
                      size: 30,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('eng_review_comment_field'),
                controller: commentCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: isArabic
                      ? 'تعليقك (اختياري)'
                      : 'Your review (optional)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              key: const Key('eng_review_submit_btn'),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      setDialogState(() => isSubmitting = true);
                      try {
                        await ref
                            .read(engineeringBuyerRepositoryProvider)
                            .submitReview(
                              transactionId: pending.transactionId,
                              rating: selectedRating,
                              comment: commentCtrl.text,
                            );
                        if (dialogCtx.mounted) {
                          Navigator.of(dialogCtx).pop(true);
                        }
                      } catch (_) {
                        setDialogState(() => isSubmitting = false);
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: ServicesDarkTokens.amber,
                foregroundColor: Colors.black,
              ),
              child: Text(isArabic ? 'إرسال التقييم' : 'Submit'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true) {
      ref.invalidate(engineeringReviewsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final reviewsAsync = ref.watch(engineeringReviewsProvider);

    return Scaffold(
      key: const Key('engineering_reviews_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'تقييماتي ومراجعاتي' : 'My Ratings & Reviews',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: ServicesDarkTokens.amber,
          labelColor: ServicesDarkTokens.amber,
          unselectedLabelColor: ServicesDarkTokens.textSecondary,
          tabs: [
            Tab(
              key: const Key('eng_reviews_tab_pending'),
              text: isArabic ? 'تقييمات منتظرة' : 'Pending',
            ),
            Tab(
              key: const Key('eng_reviews_tab_submitted'),
              text: isArabic ? 'تقييماتي المرسلة' : 'Submitted',
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: reviewsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isArabic ? 'تعذر تحميل التقييمات' : 'Failed to load reviews',
                  style: const TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  key: const Key('eng_reviews_retry_btn'),
                  onPressed: () => ref.invalidate(engineeringReviewsProvider),
                  child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          ),
          data: (bundle) => TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Pending
              bundle.pending.isEmpty
                  ? Center(
                      child: Text(
                        isArabic
                            ? 'لا توجد تقييمات منتظرة حالياً'
                            : 'No pending reviews',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: bundle.pending.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final item = bundle.pending[idx];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: ServicesDarkTokens.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: ServicesDarkTokens.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isArabic
                                      ? 'تعامل مكتمل #${item.transactionId.substring(0, item.transactionId.length > 8 ? 8 : item.transactionId.length)}'
                                      : 'Completed #${item.transactionId.substring(0, item.transactionId.length > 8 ? 8 : item.transactionId.length)}',
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.textPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              FilledButton(
                                key: Key('eng_rate_tx_${item.transactionId}'),
                                onPressed: () =>
                                    _openSubmitReviewDialog(item, isArabic),
                                style: FilledButton.styleFrom(
                                  backgroundColor: ServicesDarkTokens.amber,
                                  foregroundColor: Colors.black,
                                ),
                                child: Text(isArabic ? 'قيّم الآن' : 'Rate'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
              // Tab 2: Submitted
              bundle.submitted.isEmpty
                  ? Center(
                      child: Text(
                        isArabic
                            ? 'لم تقم بإرسال أي تقييمات بعد'
                            : 'No submitted reviews yet',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: bundle.submitted.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final rev = bundle.submitted[idx];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: ServicesDarkTokens.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: ServicesDarkTokens.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      rev.serviceTitle ??
                                          (isArabic
                                              ? 'خدمة هندسية'
                                              : 'Engineering Service'),
                                      style: const TextStyle(
                                        color: ServicesDarkTokens.textPrimary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '★ ${rev.rating}/5',
                                    style: const TextStyle(
                                      color: ServicesDarkTokens.amber,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              if (rev.comment != null &&
                                  rev.comment!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  rev.comment!,
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                              if (rev.sellerReply != null &&
                                  rev.sellerReply!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  isArabic
                                      ? 'رد مقدم الخدمة: ${rev.sellerReply}'
                                      : 'Provider reply: ${rev.sellerReply}',
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.amber,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
