import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_navigation_helper.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

class WelcomePromoCardsWidget extends StatelessWidget {
  final WelcomeComponent component;
  final bool isArabic;

  const WelcomePromoCardsWidget({
    super.key,
    required this.component,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final title = component.title(isArabic: isArabic);
    final rawCards = component.contentConfig['cards'];
    final cards = rawCards is List
        ? rawCards.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
        : const <Map<String, dynamic>>[];

    return Column(
      key: Key('welcome_component_${component.stableKey}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (cards.isEmpty && component.primaryImageUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AppNetworkImage(
              imageUrl: component.primaryImageUrl!,
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: Container(
                height: 140,
                color: const Color(0xFF1E293B),
                alignment: Alignment.center,
                child: const Icon(Icons.image_not_supported, color: Colors.white54),
              ),
            ),
          )
        else
          SizedBox(
            height: 148,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: cards.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, idx) {
                final card = cards[idx];
                final cardTitle = (isArabic ? card['titleAr'] : card['titleEn'])
                        ?.toString() ??
                    '';
                final cardSub =
                    (isArabic ? card['subtitleAr'] : card['subtitleEn'])
                        ?.toString();
                final img = card['imageUrl']?.toString();
                final nav = card['navigationTarget']?.toString();
                return InkWell(
                  onTap: nav != null
                      ? () => handleWelcomeNavigation(
                            context,
                            navigationType: nav.startsWith('https://')
                                ? 'url'
                                : 'route',
                            navigationTarget: nav,
                          )
                      : null,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 220,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16243B),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (img != null && img.isNotEmpty)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: AppNetworkImage(
                              imageUrl: img,
                              height: 64,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorWidget: Container(
                                height: 64,
                                color: Colors.white12,
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (cardSub != null && cardSub.isNotEmpty)
                          Text(
                            cardSub,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: 11.5,
                            ),
                          ),
                      ],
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
