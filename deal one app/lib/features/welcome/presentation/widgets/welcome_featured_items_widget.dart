import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/widgets/welcome_navigation_helper.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

class WelcomeFeaturedItemsWidget extends StatelessWidget {
  final WelcomeComponent component;
  final bool isArabic;

  const WelcomeFeaturedItemsWidget({
    super.key,
    required this.component,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final title = component.title(isArabic: isArabic);
    final rawItems = component.contentConfig['items'];
    final items = rawItems is List
        ? rawItems.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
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
        if (items.isEmpty)
          const SizedBox.shrink()
        else
          SizedBox(
            height: 156,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, idx) {
                final item = items[idx];
                final itemTitle = (isArabic ? item['titleAr'] : item['titleEn'])
                        ?.toString() ??
                    '';
                final price = item['priceLabel']?.toString();
                final img = item['imageUrl']?.toString();
                final route = item['route']?.toString() ?? '/';

                return InkWell(
                  onTap: () => handleWelcomeNavigation(
                    context,
                    navigationType: 'route',
                    navigationTarget: route,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 165,
                    decoration: BoxDecoration(
                      color: const Color(0xFF16243B),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (img != null && img.isNotEmpty)
                          AppNetworkImage(
                            imageUrl: img,
                            height: 84,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorWidget: Container(
                              height: 84,
                              color: Colors.white12,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white54,
                              ),
                            ),
                          )
                        else
                          Container(
                            height: 84,
                            color: Colors.white10,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.local_offer_outlined,
                              color: Colors.white54,
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                itemTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (price != null && price.isNotEmpty)
                                Text(
                                  price,
                                  style: const TextStyle(
                                    color: Color(0xFF38BDF8),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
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
