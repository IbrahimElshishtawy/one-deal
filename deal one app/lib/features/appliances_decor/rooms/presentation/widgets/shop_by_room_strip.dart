import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/appliances_decor/rooms/domain/models/room_category_model.dart';

class ShopByRoomStrip extends StatelessWidget {
  final List<RoomCategoryModel> rooms;
  final ValueChanged<RoomCategoryModel> onRoomTap;
  final double horizontalPadding;

  const ShopByRoomStrip({
    super.key,
    required this.rooms,
    required this.onRoomTap,
    this.horizontalPadding = CommerceDesignTokens.spaceLg,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return SizedBox(
      height: 156,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        scrollDirection: Axis.horizontal,
        itemCount: rooms.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: CommerceDesignTokens.spaceMd),
        itemBuilder: (context, index) {
          final room = rooms[index];
          final title = isArabic ? room.nameAr : room.nameEn;
          final subtitle = isArabic ? room.descriptionAr : room.descriptionEn;

          return InkWell(
            key: Key('room_card_${room.slug}'),
            borderRadius: BorderRadius.circular(CommerceDesignTokens.radiusLg),
            onTap: () => onRoomTap(room),
            child: Container(
              width: 152,
              decoration: CommerceDesignTokens.cardDecoration(context),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: room.coverImageUrl != null &&
                            room.coverImageUrl!.isNotEmpty
                        ? Image.network(
                            room.coverImageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                _RoomImagePlaceholder(slug: room.slug),
                          )
                        : _RoomImagePlaceholder(slug: room.slug),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(CommerceDesignTokens.spaceSm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: CommerceDesignTokens.titleSmall(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null && subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            style: CommerceDesignTokens.caption(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
    );
  }
}

class _RoomImagePlaceholder extends StatelessWidget {
  final String slug;

  const _RoomImagePlaceholder({required this.slug});

  IconData _iconForSlug(String value) {
    switch (value) {
      case 'kitchen':
        return Icons.kitchen_rounded;
      case 'living-room':
        return Icons.weekend_rounded;
      case 'bedroom':
        return Icons.bed_rounded;
      case 'kids-room':
        return Icons.toys_rounded;
      case 'bathroom':
        return Icons.bathtub_rounded;
      case 'office':
        return Icons.desk_rounded;
      default:
        return Icons.lightbulb_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CommerceDesignTokens.surfaceMutedOf(context),
      alignment: Alignment.center,
      child: Icon(
        _iconForSlug(slug),
        size: 36,
        color: CommerceDesignTokens.primaryAccentOf(context),
      ),
    );
  }
}
