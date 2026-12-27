import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/auth/presentation/providers/auth_providers.dart';
import 'package:market_space/features/seller_profile/domain/entities/seller_profile.dart';
import 'package:market_space/features/seller_profile/presentation/providers/seller_profile_providers.dart';
import 'package:market_space/features/seller_profile/presentation/widgets/seller_identity_and_stats_section.dart';
import 'package:market_space/features/seller_profile/presentation/widgets/seller_profile_tab_views.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Seller Public Profile & Storefront ("ملف البائع") screen — Dark Mode Arabic RTL.
///
/// Uses `NestedScrollView` with `SliverAppBar` cover banner, identity + stats
/// section, and pinned underline tabs (`الإعلانات`, `التقييمات`, `عن المتجر`).
/// Automatically switches between **Buyer Mode** and **Owner Mode**.
class SellerPublicProfilePage extends ConsumerStatefulWidget {
  final String sellerId;

  const SellerPublicProfilePage({super.key, required this.sellerId});

  @override
  ConsumerState<SellerPublicProfilePage> createState() =>
      _SellerPublicProfilePageState();
}

class _SellerPublicProfilePageState
    extends ConsumerState<SellerPublicProfilePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const Color _bg = Color(0xFF0F1115);
  static const Color _amber = Color(0xFFF59E0B);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _shareProfile(SellerProfile profile) async {
    final link = 'https://dealone.app/stores/${profile.id}';
    await Clipboard.setData(ClipboardData(text: '${profile.name}\n$link'));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ رابط المتجر للمشاركة'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _callSeller(SellerProfile profile) async {
    final phone = profile.phone?.trim();
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رقم الهاتف غير متاح حالياً')),
      );
      return;
    }
    final uri = Uri(scheme: 'tel', path: phone);
    await launchUrl(uri);
  }

  Future<void> _openMaps(SellerProfile profile) async {
    final Uri uri = (profile.latitude != null && profile.longitude != null)
        ? Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${profile.latitude},${profile.longitude}',
          )
        : Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(profile.locationText)}',
          );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _showMoreOptions(SellerProfile profile, {required bool isOwnerMode}) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14171C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.link_rounded, color: Colors.white),
              title: const Text(
                'نسخ رابط المتجر',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _shareProfile(profile);
              },
            ),
            if (!isOwnerMode)
              ListTile(
                leading: const Icon(
                  Icons.flag_outlined,
                  color: Color(0xFFEF4444),
                ),
                title: const Text(
                  'الإبلاغ عن البائع',
                  style: TextStyle(color: Color(0xFFF87171)),
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final ok = await ref
                      .read(
                        sellerProfileControllerProvider(
                          widget.sellerId,
                        ).notifier,
                      )
                      .reportSeller('إبلاغ من صفحة ملف البائع');
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok ? 'تم إرسال البلاغ للمراجعة' : 'تعذر إرسال البلاغ',
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sellerProfileControllerProvider(widget.sellerId));
    final currentUserId = ref.watch(authControllerProvider).valueOrNull?.id;
    final profile = state.profile;
    final isOwnerMode =
        currentUserId != null &&
        profile != null &&
        (currentUserId == profile.ownerUserId || currentUserId == profile.id);

    if (state.isLoadingProfile && profile == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: CircularProgressIndicator(color: _amber)),
      );
    }

    if (state.error != null && profile == null) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Color(0xFFEF4444),
                size: 46,
              ),
              const SizedBox(height: 12),
              const Text(
                'تعذر تحميل ملف البائع',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () => ref.invalidate(
                  sellerProfileControllerProvider(widget.sellerId),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _amber,
                  foregroundColor: const Color(0xFF111827),
                ),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }

    final resolvedProfile = profile ?? SellerProfile(id: widget.sellerId, name: 'متجر');

    return Scaffold(
      backgroundColor: _bg,
      body: RefreshIndicator(
        color: _amber,
        backgroundColor: const Color(0xFF1A1D21),
        onRefresh: () => ref
            .read(sellerProfileControllerProvider(widget.sellerId).notifier)
            .loadAll(),
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            // Module 1: Cover Banner SliverAppBar
            SliverAppBar(
              expandedHeight: 175,
              pinned: true,
              backgroundColor: _bg,
              automaticallyImplyLeading: false,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (resolvedProfile.coverUrl != null &&
                        resolvedProfile.coverUrl!.isNotEmpty)
                      AppNetworkImage(
                        imageUrl: resolvedProfile.coverUrl!,
                        fit: BoxFit.cover,
                      )
                    else
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                          ),
                        ),
                      ),
                    // Bottom gradient scrim blending into #0F1115
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Color(0x880F1115),
                            _bg,
                          ],
                          stops: [0.35, 0.78, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              title: Row(
                children: [
                  _CircleGlassButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => context.pop(),
                  ),
                  const Spacer(),
                  _CircleGlassButton(
                    icon: Icons.share_outlined,
                    onTap: () => _shareProfile(resolvedProfile),
                  ),
                  const SizedBox(width: 8),
                  _CircleGlassButton(
                    icon: Icons.more_horiz_rounded,
                    onTap: () => _showMoreOptions(
                      resolvedProfile,
                      isOwnerMode: isOwnerMode,
                    ),
                  ),
                ],
              ),
            ),

            // Module 2: Identity + Stats + Action Buttons
            SliverToBoxAdapter(
              child: SellerIdentityAndStatsSection(
                profile: resolvedProfile,
                isOwnerMode: isOwnerMode,
                onChatTap: () => context.push(RouteNames.conversations),
                onCallTap: () => _callSeller(resolvedProfile),
                onFollowTap: () => ref
                    .read(
                      sellerProfileControllerProvider(widget.sellerId).notifier,
                    )
                    .toggleFollow(),
                onEditProfileTap: () => context.push(RouteNames.sellerCenter),
                onSellerCenterTap: () => context.push(RouteNames.sellerCenter),
              ),
            ),

            // Module 3: Pinned Underline Tabs
            SliverPersistentHeader(
              pinned: true,
              delegate: _PinnedTabBarDelegate(
                TabBar(
                  controller: _tabController,
                  indicatorColor: _amber,
                  indicatorWeight: 2.5,
                  labelColor: Colors.white,
                  unselectedLabelColor: const Color(0xFF94A3B8),
                  labelStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  dividerColor: const Color(0xFF2A2F36),
                  tabs: [
                    Tab(
                      text: 'الإعلانات (${resolvedProfile.activeListingsCount})',
                    ),
                    Tab(text: 'التقييمات (${resolvedProfile.reviewsCount})'),
                    const Tab(text: 'عن المتجر'),
                  ],
                ),
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabController,
            children: [
              SellerListingsTabView(
                sections: resolvedProfile.activeSections,
                activeSectionSlug: state.activeSectionSlug,
                listings: state.listings,
                isLoading: state.isLoadingListings,
                onSectionSelected: (slug) => ref
                    .read(
                      sellerProfileControllerProvider(widget.sellerId).notifier,
                    )
                    .selectSection(slug),
                onListingTap: (item) => context.push('/listings/${item.id}'),
                onLoadMore: () => ref
                    .read(
                      sellerProfileControllerProvider(widget.sellerId).notifier,
                    )
                    .loadListings(),
              ),
              SellerReviewsTabView(
                profile: resolvedProfile,
                reviews: state.reviews,
                isLoading: state.isLoadingReviews,
              ),
              SellerAboutTabView(
                profile: resolvedProfile,
                onOpenMapsTap: () => _openMaps(resolvedProfile),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleGlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleGlassButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.48),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

class _PinnedTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  const _PinnedTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: const Color(0xFF0F1115), child: tabBar);
  }

  @override
  bool shouldRebuild(covariant _PinnedTabBarDelegate oldDelegate) => false;
}
