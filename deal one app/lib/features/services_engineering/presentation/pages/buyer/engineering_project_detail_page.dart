import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Project Dashboard (Phase 4).
///
/// Displays project summary, overall progress, deep-links to Project Budget &
/// Project Library, Milestones lifecycle with Buyer Review, and Project Members.
class EngineeringProjectDetailPage extends ConsumerWidget {
  final String projectId;

  const EngineeringProjectDetailPage({
    super.key,
    required this.projectId,
  });

  Future<void> _reviewMilestone(
    BuildContext context,
    WidgetRef ref,
    EngineeringProjectMilestoneEntity milestone,
    String decision,
    bool isArabic,
  ) async {
    String? reason;
    if (decision == 'REJECT') {
      final ctrl = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: ServicesDarkTokens.surface,
          title: Text(
            isArabic ? 'سبب رفض المرحلة' : 'Rejection Reason',
            style: const TextStyle(color: ServicesDarkTokens.textPrimary),
          ),
          content: TextField(
            key: const Key('eng_milestone_reject_reason_field'),
            controller: ctrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: isArabic ? 'اذكر السبب...' : 'Enter reason...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              key: const Key('eng_milestone_reject_confirm_btn'),
              onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
              child: Text(isArabic ? 'تأكيد الرفض' : 'Confirm Reject'),
            ),
          ],
        ),
      );
      if (reason == null || reason.isEmpty) return;
    }

    await ref.read(engineeringBuyerRepositoryProvider).reviewMilestone(
          projectId: projectId,
          milestoneId: milestone.id,
          decision: decision,
          reason: reason,
          expectedVersion: milestone.version,
        );
    ref.invalidate(engineeringProjectDetailProvider(projectId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final detailAsync = ref.watch(engineeringProjectDetailProvider(projectId));

    return Scaffold(
      key: const Key('engineering_project_detail_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'تفاصيل المشروع الهندسي' : 'Engineering Project Details',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: ElevatedButton(
              onPressed: () =>
                  ref.invalidate(engineeringProjectDetailProvider(projectId)),
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ),
          data: (detail) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Project Summary Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: ServicesDarkTokens.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: ServicesDarkTokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        detail.summary.name,
                        style: const TextStyle(
                          color: ServicesDarkTokens.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (detail.overallProgressPercent / 100.0)
                            .clamp(0.0, 1.0),
                        color: ServicesDarkTokens.amber,
                        backgroundColor: ServicesDarkTokens.surfaceElevated,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isArabic
                            ? 'نسبة الإنجاز الكلية: ${detail.overallProgressPercent}%'
                            : 'Overall Progress: ${detail.overallProgressPercent}%',
                        style: const TextStyle(
                          color: ServicesDarkTokens.amber,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => context.push(
                              RouteNames.engineeringProjectBudgetFor(projectId),
                            ),
                            icon: const Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 16,
                            ),
                            label: Text(
                              isArabic ? 'الميزانية والتكاليف' : 'Budget',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => context.push(
                              RouteNames.engineeringProjectLibraryFor(projectId),
                            ),
                            icon: const Icon(
                              Icons.folder_copy_outlined,
                              size: 16,
                            ),
                            label: Text(
                              isArabic ? 'مكتبة المشروع' : 'Library',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isArabic ? 'مراحل التنفيذ' : 'Project Milestones',
                  style: const TextStyle(
                    color: ServicesDarkTokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (detail.milestones.isEmpty)
                  Text(
                    isArabic
                        ? 'لا توجد مراحل مسجلة بعد'
                        : 'No milestones added yet',
                    style: const TextStyle(
                      color: ServicesDarkTokens.textSecondary,
                    ),
                  )
                else
                  ...detail.milestones.map((m) {
                    final canReview =
                        m.status == 'SUBMITTED' || m.status == 'UNDER_REVIEW';
                    return Container(
                      key: Key('eng_milestone_card_${m.id}'),
                      margin: const EdgeInsets.only(bottom: 10),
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
                                  m.title,
                                  style: const TextStyle(
                                    color: ServicesDarkTokens.textPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                '${m.progressPercent}% • ${m.status}',
                                style: const TextStyle(
                                  color: ServicesDarkTokens.amber,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          if (canReview) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                FilledButton(
                                  key: Key('eng_milestone_approve_${m.id}'),
                                  onPressed: () => _reviewMilestone(
                                    context,
                                    ref,
                                    m,
                                    'APPROVE',
                                    isArabic,
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: ServicesDarkTokens.amber,
                                    foregroundColor: Colors.black,
                                  ),
                                  child: Text(isArabic ? 'اعتماد' : 'Approve'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  key: Key('eng_milestone_reject_${m.id}'),
                                  onPressed: () => _reviewMilestone(
                                    context,
                                    ref,
                                    m,
                                    'REJECT',
                                    isArabic,
                                  ),
                                  child: Text(isArabic ? 'رفض' : 'Reject'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
              ],
            );
          },
        ),
      ),
    );
  }
}
