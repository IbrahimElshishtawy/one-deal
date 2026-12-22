import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Horizontal strip of Admin-managed Editorial Collections for Appliances & Decor.
class EditorialCollectionsStrip extends StatelessWidget {
  final List<EditorialCollectionModel> collections;
  final void Function(EditorialCollectionModel collection) onCollectionTap;
  final double horizontalPadding;

  const EditorialCollectionsStrip({
    super.key,
    required this.collections,
    required this.onCollectionTap,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    if (collections.isEmpty) return const SizedBox.shrink();
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Column(
      key: const Key('editorial_collections_strip'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            16,
            horizontalPadding,
            10,
          ),
          child: Text(
            isArabic ? 'تجميعات مختارة لك' : 'Curated Collections',
            style: CommerceDesignTokens.titleLarge(context),
          ),
        ),
        SizedBox(
          height: 154,
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            scrollDirection: Axis.horizontal,
            itemCount: collections.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final collection = collections[index];
              return _EditorialCollectionCard(
                collection: collection,
                isArabic: isArabic,
                onTap: () => onCollectionTap(collection),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EditorialCollectionCard extends StatelessWidget {
  final EditorialCollectionModel collection;
  final bool isArabic;
  final VoidCallback onTap;

  const _EditorialCollectionCard({
    required this.collection,
    required this.isArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final title = collection.localizedTitle(isArabic);
    final desc = collection.localizedDescription(isArabic);

    return GestureDetector(
      key: Key('editorial_collection_card_${collection.slug}'),
      onTap: onTap,
      child: SizedBox(
        width: 220,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (collection.coverImageUrl != null &&
                  collection.coverImageUrl!.trim().isNotEmpty)
                AppNetworkImage(
                  imageUrl: collection.coverImageUrl!,
                  fit: BoxFit.cover,
                  variantSize: ImageVariantSize.mediumCard,
                  backgroundColor: const Color(0xFF16191E),
                )
              else
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1B2B48), Color(0xFF0F172A)],
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.auto_awesome_mosaic_rounded,
                      size: 36,
                      color: Colors.white38,
                    ),
                  ),
                ),

              // Premium dark gradient overlay for crisp Arabic/English typography
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.12),
                      Colors.black.withValues(alpha: 0.78),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 11.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
