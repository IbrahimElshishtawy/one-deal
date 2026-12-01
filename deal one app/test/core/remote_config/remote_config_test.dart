import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/remote_config/remote_app_config.dart';

void main() {
  group('RemoteAppConfig', () {
    test('parses reordered navigation tabs, hidden icons, and emergency switches', () {
      final config = RemoteAppConfig.fromJson({
        'version': 4,
        'etag': 'abc123etag',
        'minAppVersion': '1.0.0',
        'navigation': {
          'buyerTabs': [
            {
              'id': 'profile',
              'labelAr': 'حسابي',
              'labelEn': 'Profile',
              'icon': 'person',
              'route': '/profile',
              'order': 1,
              'visible': true,
              'enabled': true,
              'audience': 'all',
            },
            {
              'id': 'home',
              'labelAr': 'الرئيسية',
              'labelEn': 'Home',
              'icon': 'home',
              'route': '/',
              'order': 0,
              'visible': true,
              'enabled': true,
              'audience': 'all',
            },
          ],
        },
        'screenLayouts': {
          'headerIcons': [
            {
              'key': 'notifications_bell',
              'labelAr': 'الإشعارات',
              'labelEn': 'Notifications',
              'icon': 'notifications',
              'order': 0,
              'visible': false,
              'enabled': true,
              'audience': 'all',
            },
          ],
        },
        'pages': [
          {'route': '/listings/create', 'enabled': false},
        ],
        'mediaLimits': {
          'maxImagesPerListing': 6,
          'maxVideoDurationSec': 45,
        },
        'emergencySwitches': {
          'maintenanceMode': false,
          'disableListingCreation': true,
          'disabledSections': ['fashion'],
        },
        'featureFlags': {
          'video_upload_enabled': false,
          'chat_enabled': true,
        },
      });

      expect(config.version, 4);
      expect(config.buyerTabs.first.id, 'home');
      expect(config.buyerTabs.last.id, 'profile');
      expect(config.isElementVisible('headerIcons', 'notifications_bell'), isFalse);
      expect(config.isPageEnabled('/listings/create'), isFalse);
      expect(config.mediaLimits.maxImagesPerListing, 6);
      expect(config.emergencySwitches.disableListingCreation, isTrue);
      expect(config.isSectionDisabled('fashion'), isTrue);
      expect(config.isFeatureEnabled('video_upload_enabled'), isFalse);
      expect(config.isFeatureEnabled('chat_enabled'), isTrue);
    });

    test('safeDefaults provides resilient fallback when offline (Acceptance #11)', () {
      final fallback = RemoteAppConfig.safeDefaults();
      expect(fallback.version, 0);
      expect(fallback.mediaLimits.maxImagesPerListing, 10);
      expect(fallback.emergencySwitches.maintenanceMode, isFalse);
      expect(fallback.isPageEnabled('/'), isTrue);
    });
  });
}
