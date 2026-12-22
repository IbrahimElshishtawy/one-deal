import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/rooms/domain/models/room_category_model.dart';
import 'package:market_space/features/appliances_decor/rooms/presentation/widgets/shop_by_room_strip.dart';

void main() {
  group('Phase 4 — Shop by Room Strip & Models', () {
    testWidgets('renders rooms in RTL and triggers onRoomTap callback', (tester) async {
      RoomCategoryModel? tappedRoom;
      final rooms = [
        RoomCategoryModel.fromJson({
          'id': 'r-1',
          'slug': 'kitchen',
          'nameAr': 'المطبخ',
          'nameEn': 'Kitchen',
          'descriptionAr': 'أجهزة ومستلزمات المطبخ',
          'sortOrder': 0,
          'productsCount': 18,
          'linkedCategorySlugs': ['large-appliances'],
        }),
        RoomCategoryModel.fromJson({
          'id': 'r-2',
          'slug': 'living-room',
          'nameAr': 'غرفة المعيشة',
          'nameEn': 'Living Room',
          'sortOrder': 1,
          'productsCount': 24,
          'linkedCategorySlugs': ['furniture'],
        }),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: ShopByRoomStrip(
                rooms: rooms,
                onRoomTap: (room) => tappedRoom = room,
              ),
            ),
          ),
        ),
      );

      expect(find.text('المطبخ'), findsOneWidget);
      expect(find.text('غرفة المعيشة'), findsOneWidget);

      await tester.tap(find.byKey(const Key('room_card_kitchen')));
      await tester.pump();
      expect(tappedRoom?.slug, 'kitchen');
    });
  });
}
