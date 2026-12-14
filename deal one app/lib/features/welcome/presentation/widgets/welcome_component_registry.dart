import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_announcement_widget.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_categories_preview_widget.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_cta_buttons_widget.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_custom_section_widget.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_featured_items_widget.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_footer_widget.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_header_widget.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_hero_banner_widget.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_promo_cards_widget.dart';

typedef WelcomeComponentBuilder =
    Widget Function(
      BuildContext context,
      WelcomeComponent component,
      bool isArabic,
    );

/// Registry mapping each [WelcomeComponentType] to an independent widget.
/// Unknown types and individual component errors are isolated so one failure
/// can never crash the Welcome Screen.
class WelcomeComponentRegistry {
  static final Map<WelcomeComponentType, WelcomeComponentBuilder> _builders = {
    WelcomeComponentType.header: (ctx, c, ar) =>
        WelcomeHeaderWidget(component: c, isArabic: ar),
    WelcomeComponentType.heroBanner: (ctx, c, ar) =>
        WelcomeHeroBannerWidget(component: c, isArabic: ar),
    WelcomeComponentType.announcement: (ctx, c, ar) =>
        WelcomeAnnouncementWidget(component: c, isArabic: ar),
    WelcomeComponentType.promoCards: (ctx, c, ar) =>
        WelcomePromoCardsWidget(component: c, isArabic: ar),
    WelcomeComponentType.categoriesPreview: (ctx, c, ar) =>
        WelcomeCategoriesPreviewWidget(component: c, isArabic: ar),
    WelcomeComponentType.featuredItems: (ctx, c, ar) =>
        WelcomeFeaturedItemsWidget(component: c, isArabic: ar),
    WelcomeComponentType.ctaButtons: (ctx, c, ar) =>
        WelcomeCtaButtonsWidget(component: c, isArabic: ar),
    WelcomeComponentType.footer: (ctx, c, ar) =>
        WelcomeFooterWidget(component: c, isArabic: ar),
    WelcomeComponentType.customSection: (ctx, c, ar) =>
        WelcomeCustomSectionWidget(component: c, isArabic: ar),
  };

  static Widget buildComponent(
    BuildContext context,
    WelcomeComponent component, {
    required bool isArabic,
  }) {
    if (!component.isEnabled || !component.isVisible) {
      return const SizedBox.shrink();
    }
    final builder = _builders[component.type];
    if (builder == null) {
      // Unknown component type fails gracefully without crashing.
      return const SizedBox.shrink();
    }
    try {
      return builder(context, component, isArabic);
    } catch (_) {
      return const SizedBox.shrink();
    }
  }
}
