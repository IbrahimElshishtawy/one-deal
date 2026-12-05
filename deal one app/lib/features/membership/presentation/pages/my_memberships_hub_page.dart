import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/utils/responsive_utils.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';
import 'package:market_space/features/membership/presentation/providers/membership_providers.dart';

/// Unified Multi-Section Memberships Hub where a user can:
/// - View independent status across all 6 Deal One sections
/// - Switch directly into any approved section's management dashboard
/// - Start, continue, or resubmit onboarding in any other section
class MyMembershipsHubPage extends ConsumerWidget {
  const MyMembershipsHubPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final hPad = context.horizontalScreenPadding;
    final membershipsAsync = ref.watch(mySectionMembershipsProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        title: Text(
          isArabic ? 'عضوياتي التجارية بالأقسام' : 'My Section Memberships',
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(mySectionMembershipsProvider.future),
        child: membershipsAsync.when(
          loading: () =>
              const Center(child: CircularProgressIndicator.adaptive()),
          error: (err, _) => DealOneErrorStateView(
            error: err.toString(),
            onRetry: () => ref.invalidate(mySectionMembershipsProvider),
          ),
          data: (snapshot) {
            if (snapshot.items.isEmpty) {
              return DealOneEmptyStateView(
                icon: Icons.storefront_outlined,
                title: isArabic
                    ? 'لا توجد أقسام متاحة'
                    : 'No sections available',
                description: isArabic
                    ? 'سجّل الدخول لعرض عضوياتك في أقسام ديل وان.'
                    : 'Sign in to view your Deal One section memberships.',
              );
            }

            return ListView.separated(
              padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 32),
              itemCount: snapshot.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = snapshot.items[index];
                return _SectionMembershipCard(item: item, isArabic: isArabic);
              },
            );
          },
        ),
      ),
    );
  }
}

class _SectionMembershipCard extends StatelessWidget {
  final SectionMembershipItemEntity item;
  final bool isArabic;

  const _SectionMembershipCard({required this.item, required this.isArabic});

  Color _statusColor(SectionMembershipStatus status) {
    switch (status) {
      case SectionMembershipStatus.approved:
        return const Color(0xFF16A34A);
      case SectionMembershipStatus.pending:
      case SectionMembershipStatus.underReview:
        return const Color(0xFFD97706);
      case SectionMembershipStatus.needsMoreInformation:
        return const Color(0xFFEA580C);
      case SectionMembershipStatus.rejected:
      case SectionMembershipStatus.suspended:
        return const Color(0xFFDC2626);
      default:
        return DealOneTokens.navy;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(item.status);
    final slug = item.section.slug;

    return Container(
      key: Key('membership_hub_card_$slug'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: AppRadii.lg,
        border: Border.all(color: DealOneTokens.cardBorderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.section.name(isArabic),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: DealOneTokens.textPrimaryOf(context),
                      ),
                    ),
                    if (item.activityName(isArabic) != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.activityName(isArabic)!,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DealOneTokens.textSecondaryOf(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.status.label(isArabic),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          if (item.status == SectionMembershipStatus.rejected &&
              item.latestApplication?.rejectionReason != null) ...[
            const SizedBox(height: 8),
            Text(
              '${isArabic ? 'سبب الرفض:' : 'Rejection reason:'} ${item.latestApplication!.rejectionReason!}',
              style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
            ),
          ],
          if (item.status == SectionMembershipStatus.suspended &&
              item.suspensionReason != null) ...[
            const SizedBox(height: 8),
            Text(
              '${isArabic ? 'سبب الإيقاف:' : 'Suspension reason:'} ${item.suspensionReason!}',
              style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
            ),
          ],
          const SizedBox(height: 12),
          if (item.isApproved)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: Key('membership_open_dashboard_$slug'),
                onPressed: () {
                  final mode = slug == MapCategoryRegistry.servicesSlug
                      ? 'services'
                      : slug == MapCategoryRegistry.buildingMaterialsSlug
                      ? 'products'
                      : 'listings';
                  context.push(RouteNames.sellerManagementFor(slug, mode));
                },
                icon: const Icon(Icons.dashboard_rounded, size: 18),
                label: Text(
                  isArabic ? 'فتح لوحة إدارة القسم' : 'Open Section Dashboard',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: DealOneTokens.navy,
                  foregroundColor: Colors.white,
                ),
              ),
            )
          else if (item.status == SectionMembershipStatus.notApplied ||
              item.status == SectionMembershipStatus.draft ||
              item.status == SectionMembershipStatus.needsMoreInformation ||
              item.status == SectionMembershipStatus.rejected)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: Key('membership_apply_btn_$slug'),
                onPressed: () =>
                    context.push(RouteNames.sectionOnboardingFor(slug)),
                icon: const Icon(Icons.storefront_rounded, size: 18),
                label: Text(
                  item.status == SectionMembershipStatus.notApplied
                      ? item.section.joinCta(isArabic)
                      : item.status == SectionMembershipStatus.draft
                      ? (isArabic ? 'استكمال الطلب' : 'Continue Draft')
                      : (isArabic ? 'تحديث وإعادة الإرسال' : 'Resubmit'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
