import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/seller_center/domain/entities/property_workspace_models.dart';

void main() {
  group('PropertyWorkspaceEntity.fromJson', () {
    test('parses workspace KPIs, smart alerts, tabs, and lifecycle flags', () {
      final entity = PropertyWorkspaceEntity.fromJson({
        'listing': {'id': 'abc', 'title': 'شقة فاخرة', 'price': 3500000},
        'kpis': {
          'viewsCount': 120,
          'favoritesCount': 14,
          'inquiriesCount': 5,
          'contactRevealsCount': 8,
          'viewingsCount': 2,
          'completenessScore': 85,
        },
        'alerts': [
          {
            'code': 'missing_photos',
            'severity': 'warning',
            'titleAr': 'أضف المزيد من الصور',
            'titleEn': 'Add more photos',
            'actionType': 'edit',
          },
        ],
        'tabs': {
          'interestedCount': 21,
          'favoritesCount': 14,
          'inquiriesCount': 5,
          'unansweredInquiriesCount': 2,
          'viewingsCount': 2,
          'pendingViewingsCount': 1,
          'commentsCount': 0,
          'reviewsCount': 0,
          'commentsSupported': false,
          'reviewsSupported': false,
        },
        'lifecycle': {
          'canEdit': true,
          'canRenew': false,
          'canPause': true,
          'canResume': false,
          'canMarkSoldOrRented': true,
          'canDuplicate': true,
          'canArchive': true,
          'canDelete': true,
          'dealsCount': 0,
        },
      });

      expect(entity.kpis.viewsCount, 120);
      expect(entity.kpis.favoritesCount, 14);
      expect(entity.alerts.length, 1);
      expect(entity.alerts.first.code, 'missing_photos');
      expect(entity.tabs.commentsSupported, false);
      expect(entity.lifecycle.canMarkSoldOrRented, true);
    });
  });

  group('PropertyInterestedEntity.fromJson', () {
    test('separates individualBookings and openHouseBookings cleanly', () {
      final entity = PropertyInterestedEntity.fromJson({
        'favorites': [
          {
            'id': 'f1',
            'buyerUserId': 'u1',
            'buyerDisplayName': 'أحمد',
            'contactStatus': 'not_contacted',
            'canInitiateOutreach': true,
          },
        ],
        'inquiries': [],
        'viewings': {
          'individualBookings': [
            {
              'id': 'b1',
              'type': 'individual',
              'buyerUserId': 'u1',
              'buyerDisplayName': 'أحمد',
              'status': 'pending',
            },
          ],
          'openHouseBookings': [
            {
              'id': 'oh1',
              'type': 'open_house',
              'buyerUserId': 'u2',
              'buyerDisplayName': 'سارة',
              'status': 'CONFIRMED',
            },
          ],
        },
      });

      expect(entity.favorites.length, 1);
      expect(entity.favorites.first.canInitiateOutreach, true);
      expect(entity.individualBookings.length, 1);
      expect(entity.openHouseBookings.length, 1);
    });
  });
}
