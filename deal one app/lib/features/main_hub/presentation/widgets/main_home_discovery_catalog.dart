import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/main_hub/presentation/theme/main_home_dark_tokens.dart';

/// A single structured discovery entry on the Deal One Main Home screen.
class HomeDiscoveryChannel {
  final String id;
  final String groupId;
  final String titleAr;
  final String subtitleAr;
  final IconData icon;
  final Color accentColor;
  final String route;

  const HomeDiscoveryChannel({
    required this.id,
    required this.groupId,
    required this.titleAr,
    required this.subtitleAr,
    required this.icon,
    required this.accentColor,
    required this.route,
  });
}

class HomeDiscoveryGroup {
  final String id;
  final String labelAr;
  final IconData icon;

  const HomeDiscoveryGroup(this.id, this.labelAr, this.icon);
}

/// 42 structured, production-routed discovery channels covering all 6 sections,
/// stores, companies, engineering offices, showrooms, and specialized workflows.
class MainHomeDiscoveryCatalog extends StatefulWidget {
  const MainHomeDiscoveryCatalog({super.key});

  static const List<HomeDiscoveryGroup> groups = [
    HomeDiscoveryGroup('featured', 'مميز', Icons.auto_awesome_rounded),
    HomeDiscoveryGroup('entities', 'متاجر وشركات ومكاتب', Icons.business_rounded),
    HomeDiscoveryGroup('real_estate', 'العقارات', Icons.apartment_rounded),
    HomeDiscoveryGroup('cars', 'السيارات والصيانة', Icons.directions_car_rounded),
    HomeDiscoveryGroup('fashion', 'الأزياء', Icons.checkroom_rounded),
    HomeDiscoveryGroup('appliances', 'الأجهزة والديكور', Icons.weekend_rounded),
    HomeDiscoveryGroup('building', 'البناء والكهرباء', Icons.construction_rounded),
    HomeDiscoveryGroup('services', 'الخدمات والهندسة', Icons.engineering_rounded),
  ];

  static const List<HomeDiscoveryChannel> channels = [
    // 1. Featured (6)
    HomeDiscoveryChannel(
      id: 'f_trending',
      groupId: 'featured',
      titleAr: 'الأكثر طلباً الآن',
      subtitleAr: 'المنتجات والخدمات الأعلى تفاعلاً',
      icon: Icons.local_fire_department_rounded,
      accentColor: Color(0xFFEF4444),
      route: '/search?sort=popular',
    ),
    HomeDiscoveryChannel(
      id: 'f_deals',
      groupId: 'featured',
      titleAr: 'عروض وخصومات اليوم',
      subtitleAr: 'تخفيضات حصرية لفترة محدودة',
      icon: Icons.local_offer_rounded,
      accentColor: Color(0xFFF59E0B),
      route: '/search?hasDiscount=true',
    ),
    HomeDiscoveryChannel(
      id: 'f_top_rated',
      groupId: 'featured',
      titleAr: 'الأعلى تقييماً',
      subtitleAr: 'تقييمات موثقة من العملاء',
      icon: Icons.star_rounded,
      accentColor: Color(0xFFEAB308),
      route: '/search?sort=rating',
    ),
    HomeDiscoveryChannel(
      id: 'f_new',
      groupId: 'featured',
      titleAr: 'وصل حديثاً',
      subtitleAr: 'أحدث الإعلانات المضافة اليوم',
      icon: Icons.new_releases_rounded,
      accentColor: Color(0xFF10B981),
      route: '/search?sort=newest',
    ),
    HomeDiscoveryChannel(
      id: 'f_nearby_map',
      groupId: 'featured',
      titleAr: 'استكشف على الخريطة',
      subtitleAr: 'أقرب المتاجر والعقارات والمراكز',
      icon: Icons.map_rounded,
      accentColor: Color(0xFF3B82F6),
      route: '/maps',
    ),
    HomeDiscoveryChannel(
      id: 'f_compare',
      groupId: 'featured',
      titleAr: 'مقارنة ذكية',
      subtitleAr: 'قارن الأسعار والمواصفات بسهولة',
      icon: Icons.compare_arrows_rounded,
      accentColor: Color(0xFF8B5CF6),
      route: '/compare',
    ),

    // 2. Stores, Companies & Offices (6)
    HomeDiscoveryChannel(
      id: 'e_verified_stores',
      groupId: 'entities',
      titleAr: 'المتاجر المعتمدة',
      subtitleAr: 'متاجر موثقة في جميع الأقسام',
      icon: Icons.verified_rounded,
      accentColor: Color(0xFF3B82F6),
      route: '/search?entity=stores&verified=true',
    ),
    HomeDiscoveryChannel(
      id: 'e_re_companies',
      groupId: 'entities',
      titleAr: 'الشركات والمطورون العقاريون',
      subtitleAr: 'شركات التطوير والتسويق العقاري',
      icon: Icons.domain_rounded,
      accentColor: Color(0xFF0EA5E9),
      route: '/real-estate?tab=developers',
    ),
    HomeDiscoveryChannel(
      id: 'e_eng_offices',
      groupId: 'entities',
      titleAr: 'المكاتب الهندسية والاستشارية',
      subtitleAr: 'تصميم معماري وإشراف هندسي',
      icon: Icons.architecture_rounded,
      accentColor: Color(0xFF14B8A6),
      route: '/services?tab=engineering',
    ),
    HomeDiscoveryChannel(
      id: 'e_car_showrooms',
      groupId: 'entities',
      titleAr: 'معارض السيارات',
      subtitleAr: 'وكلاء ومعارض معتمدة',
      icon: Icons.storefront_rounded,
      accentColor: Color(0xFFF59E0B),
      route: '/maps?category=cars',
    ),
    HomeDiscoveryChannel(
      id: 'e_maint_centers',
      groupId: 'entities',
      titleAr: 'مراكز الصيانة المعتمدة',
      subtitleAr: 'ورش ومراكز فحص وصيانة',
      icon: Icons.build_circle_rounded,
      accentColor: Color(0xFFEC4899),
      route: '/cars/maintenance',
    ),
    HomeDiscoveryChannel(
      id: 'e_wholesalers',
      groupId: 'entities',
      titleAr: 'الموردون وتجار الجملة',
      subtitleAr: 'توريدات الشركات والمشاريع',
      icon: Icons.warehouse_rounded,
      accentColor: Color(0xFF6366F1),
      route: '/search?entity=suppliers',
    ),

    // 3. Real Estate (5)
    HomeDiscoveryChannel(
      id: 're_sale',
      groupId: 'real_estate',
      titleAr: 'شقق وفيلات للبيع',
      subtitleAr: 'تمليك وكاش وتقسيط',
      icon: Icons.home_work_rounded,
      accentColor: Color(0xFF0EA5E9),
      route: '/real-estate?deal=sale',
    ),
    HomeDiscoveryChannel(
      id: 're_rent',
      groupId: 'real_estate',
      titleAr: 'عقارات للإيجار',
      subtitleAr: 'سكني ومفروش وإداري',
      icon: Icons.vpn_key_rounded,
      accentColor: Color(0xFF06B6D4),
      route: '/real-estate?deal=rent',
    ),
    HomeDiscoveryChannel(
      id: 're_projects',
      groupId: 'real_estate',
      titleAr: 'مشاريع وكمبوندات جديدة',
      subtitleAr: 'وحدات مباشرة من المطور',
      icon: Icons.location_city_rounded,
      accentColor: Color(0xFF3B82F6),
      route: '/real-estate?type=projects',
    ),
    HomeDiscoveryChannel(
      id: 're_commercial',
      groupId: 'real_estate',
      titleAr: 'مكاتب ومحلات تجارية',
      subtitleAr: 'مقرات إدارية وعيادات ومحلات',
      icon: Icons.business_center_rounded,
      accentColor: Color(0xFF8B5CF6),
      route: '/real-estate?type=commercial',
    ),
    HomeDiscoveryChannel(
      id: 're_viewings',
      groupId: 'real_estate',
      titleAr: 'حجز المعاينات والجولات',
      subtitleAr: 'معاينة ميدانية أو جولة فيديو',
      icon: Icons.event_available_rounded,
      accentColor: Color(0xFF10B981),
      route: '/viewings?section=real_estate',
    ),

    // 4. Cars & Maintenance (5)
    HomeDiscoveryChannel(
      id: 'c_listings',
      groupId: 'cars',
      titleAr: 'سيارات جديدة ومستعملة',
      subtitleAr: 'تصفح آلاف السيارات المفحوصة',
      icon: Icons.directions_car_filled_rounded,
      accentColor: Color(0xFFF59E0B),
      route: '/cars',
    ),
    HomeDiscoveryChannel(
      id: 'c_garage',
      groupId: 'cars',
      titleAr: 'ملف سياراتي (My Garage)',
      subtitleAr: 'إدارة سياراتك ومستنداتك وتاريخها',
      icon: Icons.garage_rounded,
      accentColor: Color(0xFF10B981),
      route: '/cars/garage',
    ),
    HomeDiscoveryChannel(
      id: 'c_quotes',
      groupId: 'cars',
      titleAr: 'عروض أسعار الصيانة',
      subtitleAr: 'قارن تقديرات المراكز وتفاوض',
      icon: Icons.request_quote_rounded,
      accentColor: Color(0xFF3B82F6),
      route: '/cars/maintenance-requests',
    ),
    HomeDiscoveryChannel(
      id: 'c_sos',
      groupId: 'cars',
      titleAr: 'طوارئ الطريق (SOS)',
      subtitleAr: 'ونش إنقاذ، بطارية، كاوتش فوري',
      icon: Icons.sos_rounded,
      accentColor: Color(0xFFEF4444),
      route: '/cars/emergency/winch-rescue',
    ),
    HomeDiscoveryChannel(
      id: 'c_work_orders',
      groupId: 'cars',
      titleAr: 'موافقات الإصلاح والصيانة',
      subtitleAr: 'تابع أوامر العمل والتشخيص',
      icon: Icons.build_rounded,
      accentColor: Color(0xFF8B5CF6),
      route: '/cars/work-orders',
    ),

    // 5. Fashion & Accessories (5)
    HomeDiscoveryChannel(
      id: 'fa_home',
      groupId: 'fashion',
      titleAr: 'أحدث صيحات الأزياء',
      subtitleAr: 'رجالي، حريمي، أطفال وإكسسوارات',
      icon: Icons.checkroom_rounded,
      accentColor: Color(0xFFEC4899),
      route: '/fashion',
    ),
    HomeDiscoveryChannel(
      id: 'fa_sizes',
      groupId: 'fashion',
      titleAr: 'مقاساتي وتفضيلاتي',
      subtitleAr: 'احفظ مقاساتك لتسوق أسرع',
      icon: Icons.straighten_rounded,
      accentColor: Color(0xFFF59E0B),
      route: '/fashion/sizes',
    ),
    HomeDiscoveryChannel(
      id: 'fa_wishlists',
      groupId: 'fashion',
      titleAr: 'قوائم الرغبات وسجل المشاهدة',
      subtitleAr: 'نظم اختياراتك حسب المناسبة',
      icon: Icons.favorite_rounded,
      accentColor: Color(0xFFEF4444),
      route: '/fashion/wishlists',
    ),
    HomeDiscoveryChannel(
      id: 'fa_coupons',
      groupId: 'fashion',
      titleAr: 'كوبونات وعروض الأزياء',
      subtitleAr: 'أكواد خصم فورية من المتاجر',
      icon: Icons.confirmation_number_rounded,
      accentColor: Color(0xFF10B981),
      route: '/fashion/coupons',
    ),
    HomeDiscoveryChannel(
      id: 'fa_following',
      groupId: 'fashion',
      titleAr: 'المتاجر التي أتابعها',
      subtitleAr: 'جديد العلامات التجارية المفضلة',
      icon: Icons.store_mall_directory_rounded,
      accentColor: Color(0xFF8B5CF6),
      route: '/fashion/following',
    ),

    // 6. Appliances & Decor (5)
    HomeDiscoveryChannel(
      id: 'ap_home',
      groupId: 'appliances',
      titleAr: 'أجهزة منزلية وكهربائية',
      subtitleAr: 'ثلاجات، غسالات، تكييفات وشاشات',
      icon: Icons.kitchen_rounded,
      accentColor: Color(0xFF06B6D4),
      route: '/appliances-decor',
    ),
    HomeDiscoveryChannel(
      id: 'ap_decor',
      groupId: 'appliances',
      titleAr: 'أثاث وديكور منزلي',
      subtitleAr: 'غرف معيشة ونوم وإضاءة عصرية',
      icon: Icons.weekend_rounded,
      accentColor: Color(0xFFF59E0B),
      route: '/appliances-decor?tab=decor',
    ),
    HomeDiscoveryChannel(
      id: 'ap_bundles',
      groupId: 'appliances',
      titleAr: 'باقات تجهيز الشقق',
      subtitleAr: 'عروض مجمعة بأسعار خاصة',
      icon: Icons.inventory_2_rounded,
      accentColor: Color(0xFF10B981),
      route: '/appliances-decor?tab=bundles',
    ),
    HomeDiscoveryChannel(
      id: 'ap_look',
      groupId: 'appliances',
      titleAr: 'تسوق حسب الإطلالة (Decor Look)',
      subtitleAr: 'اختر قطع الغرفة من تصميم كامل',
      icon: Icons.style_rounded,
      accentColor: Color(0xFFEC4899),
      route: '/appliances-decor?tab=looks',
    ),
    HomeDiscoveryChannel(
      id: 'ap_warranty',
      groupId: 'appliances',
      titleAr: 'أجهزة بضمان الوكيل',
      subtitleAr: 'منتجات أصلية بضمان معتمد',
      icon: Icons.verified_user_rounded,
      accentColor: Color(0xFF3B82F6),
      route: '/search?section=appliances&warranty=true',
    ),

    // 7. Building Materials & Electrical (5)
    HomeDiscoveryChannel(
      id: 'bm_home',
      groupId: 'building',
      titleAr: 'مواد البناء والإنشاء',
      subtitleAr: 'حديد، إسمنت، طوب وعوازل',
      icon: Icons.construction_rounded,
      accentColor: Color(0xFFF97316),
      route: '/construction-electrical',
    ),
    HomeDiscoveryChannel(
      id: 'bm_electrical',
      groupId: 'building',
      titleAr: 'تأسيس الكهرباء والإضاءة',
      subtitleAr: 'كابلات، لوحات ومفاتيح أصلية',
      icon: Icons.bolt_rounded,
      accentColor: Color(0xFFEAB308),
      route: '/construction-electrical?tab=electrical',
    ),
    HomeDiscoveryChannel(
      id: 'bm_rfq',
      groupId: 'building',
      titleAr: 'طلبات عروض الأسعار (RFQ)',
      subtitleAr: 'اطلب تسعيرة جملة لمشروعك',
      icon: Icons.request_page_rounded,
      accentColor: Color(0xFF3B82F6),
      route: '/purchase-requests',
    ),
    HomeDiscoveryChannel(
      id: 'bm_finishing',
      groupId: 'building',
      titleAr: 'الدهانات والسيراميك والسباكة',
      subtitleAr: 'خامات تشطيب عالية الجودة',
      icon: Icons.format_paint_rounded,
      accentColor: Color(0xFF14B8A6),
      route: '/construction-electrical?tab=finishing',
    ),
    HomeDiscoveryChannel(
      id: 'bm_contractors',
      groupId: 'building',
      titleAr: 'موردو المشاريع والمقاولات',
      subtitleAr: 'شركات التوريد المعتمدة',
      icon: Icons.local_shipping_rounded,
      accentColor: Color(0xFF6366F1),
      route: '/search?section=building&entity=suppliers',
    ),

    // 8. Services & Engineering (5)
    HomeDiscoveryChannel(
      id: 'sv_home',
      groupId: 'services',
      titleAr: 'جميع الخدمات المهنية',
      subtitleAr: 'مقدمو خدمات معتمدون ومقيمون',
      icon: Icons.handyman_rounded,
      accentColor: Color(0xFF10B981),
      route: '/services',
    ),
    HomeDiscoveryChannel(
      id: 'sv_eng',
      groupId: 'services',
      titleAr: 'استشارات وتصميم هندسي',
      subtitleAr: 'مهندسون ومكاتب استشارية',
      icon: Icons.engineering_rounded,
      accentColor: Color(0xFF0EA5E9),
      route: '/services?category=engineering',
    ),
    HomeDiscoveryChannel(
      id: 'sv_home_maint',
      groupId: 'services',
      titleAr: 'صيانة منزلية فورية',
      subtitleAr: 'سباكة، كهرباء، تكييف ونجارة',
      icon: Icons.home_repair_service_rounded,
      accentColor: Color(0xFFF59E0B),
      route: '/services?category=home-maintenance',
    ),
    HomeDiscoveryChannel(
      id: 'sv_finishing',
      groupId: 'services',
      titleAr: 'شركات التشطيب والديكور',
      subtitleAr: 'تسليم مفتاح بباقات واضحة',
      icon: Icons.design_services_rounded,
      accentColor: Color(0xFFEC4899),
      route: '/services?category=finishing',
    ),
    HomeDiscoveryChannel(
      id: 'sv_moving',
      groupId: 'services',
      titleAr: 'النقل والشحن واللوجستيات',
      subtitleAr: 'نقل أثاث وشحن بضائع بأمان',
      icon: Icons.airport_shuttle_rounded,
      accentColor: Color(0xFF8B5CF6),
      route: '/services?category=logistics',
    ),
  ];

  @override
  State<MainHomeDiscoveryCatalog> createState() => _MainHomeDiscoveryCatalogState();
}

class _MainHomeDiscoveryCatalogState extends State<MainHomeDiscoveryCatalog> {
  String _selectedGroupId = 'featured';

  void _openAllChannelsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MainHomeDarkTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        maxChildSize: 0.94,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  const Icon(Icons.explore_rounded, color: MainHomeDarkTokens.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'دليل الاستكشاف السريع (${MainHomeDiscoveryCatalog.channels.length} مسار)',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(16),
                children: [
                  for (final group in MainHomeDiscoveryCatalog.groups) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 8),
                      child: Row(
                        children: [
                          Icon(group.icon, size: 16, color: MainHomeDarkTokens.amber),
                          const SizedBox(width: 6),
                          Text(
                            group.labelAr,
                            style: const TextStyle(
                              color: MainHomeDarkTokens.amber,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: MainHomeDiscoveryCatalog.channels
                          .where((c) => c.groupId == group.id)
                          .map(
                            (ch) => ActionChip(
                              avatar: Icon(ch.icon, size: 16, color: ch.accentColor),
                              label: Text(
                                ch.titleAr,
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                              ),
                              backgroundColor: MainHomeDarkTokens.surfaceElevated,
                              side: const BorderSide(color: MainHomeDarkTokens.border),
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                GoRouter.maybeOf(context)?.push(ch.route);
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeChannels = MainHomeDiscoveryCatalog.channels
        .where((c) => c.groupId == _selectedGroupId)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'استكشف Deal One بطريقتك',
                  style: TextStyle(
                    color: MainHomeDarkTokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openAllChannelsSheet(context),
                icon: const Icon(Icons.apps_rounded, size: 16),
                label: Text(
                  'الكل (${MainHomeDiscoveryCatalog.channels.length})',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: MainHomeDarkTokens.amber,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: MainHomeDiscoveryCatalog.groups.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, index) {
              final g = MainHomeDiscoveryCatalog.groups[index];
              final selected = g.id == _selectedGroupId;
              return ChoiceChip(
                selected: selected,
                showCheckmark: false,
                avatar: Icon(
                  g.icon,
                  size: 15,
                  color: selected ? Colors.black : MainHomeDarkTokens.textSecondary,
                ),
                label: Text(
                  g.labelAr,
                  style: TextStyle(
                    color: selected ? Colors.black : MainHomeDarkTokens.textPrimary,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                selectedColor: MainHomeDarkTokens.amber,
                backgroundColor: MainHomeDarkTokens.surface,
                side: BorderSide(
                  color: selected
                      ? MainHomeDarkTokens.amber
                      : MainHomeDarkTokens.border,
                ),
                onSelected: (_) => setState(() => _selectedGroupId = g.id),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 108,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: activeChannels.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              final ch = activeChannels[index];
              return SizedBox(
                width: 186,
                child: Material(
                  color: MainHomeDarkTokens.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => GoRouter.maybeOf(context)?.push(ch.route),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: MainHomeDarkTokens.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: ch.accentColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(ch.icon, size: 18, color: ch.accentColor),
                              ),
                              const Spacer(),
                              const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 12,
                                color: MainHomeDarkTokens.textMuted,
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ch.titleAr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: MainHomeDarkTokens.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ch.subtitleAr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: MainHomeDarkTokens.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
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
    );
  }
}
