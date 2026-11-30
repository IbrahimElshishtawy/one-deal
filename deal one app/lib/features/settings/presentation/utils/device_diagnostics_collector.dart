import 'dart:io' show Platform;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:package_info_plus/package_info_plus.dart';

/// Collects ONLY safe, non-sensitive diagnostic metadata for technical problem reports.
/// Never collects tokens, passwords, phone numbers, emails, or authentication state.
class DeviceDiagnosticsCollector {
  static Future<Map<String, dynamic>> collect({
    required String localeCode,
  }) async {
    final result = <String, dynamic>{
      'locale': localeCode,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    };

    try {
      final pkg = await PackageInfo.fromPlatform();
      result['appVersion'] = pkg.version;
      result['buildNumber'] = pkg.buildNumber;
    } catch (_) {
      result['appVersion'] = '1.0.0';
      result['buildNumber'] = '1';
    }

    try {
      final deviceInfo = DeviceInfoPlugin();
      if (kIsWeb) {
        final web = await deviceInfo.webBrowserInfo;
        result['os'] = 'web';
        result['osVersion'] = web.browserName.name;
        result['deviceModel'] = web.platform ?? 'Web';
      } else if (Platform.isAndroid) {
        final android = await deviceInfo.androidInfo;
        result['os'] = 'android';
        result['osVersion'] = android.version.release;
        result['deviceModel'] = '${android.manufacturer} ${android.model}'.trim();
      } else if (Platform.isIOS) {
        final ios = await deviceInfo.iosInfo;
        result['os'] = 'ios';
        result['osVersion'] = ios.systemVersion;
        result['deviceModel'] = ios.utsname.machine;
      } else if (Platform.isLinux) {
        final linux = await deviceInfo.linuxInfo;
        result['os'] = 'linux';
        result['osVersion'] = linux.versionId ?? 'unknown';
        result['deviceModel'] = linux.name;
      } else if (Platform.isMacOS) {
        final mac = await deviceInfo.macOsInfo;
        result['os'] = 'macos';
        result['osVersion'] = mac.osRelease;
        result['deviceModel'] = mac.model;
      } else if (Platform.isWindows) {
        final win = await deviceInfo.windowsInfo;
        result['os'] = 'windows';
        result['osVersion'] = '${win.majorVersion}.${win.minorVersion}';
        result['deviceModel'] = win.productName;
      }
    } catch (_) {
      result['os'] = kIsWeb ? 'web' : 'unknown';
    }

    return result;
  }
}
