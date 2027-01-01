import 'package:market_space/core/config/app_config.dart';

class ConfigValidator {
  static void validate(AppConfig config) {
    if (config.apiBaseUrl.trim().isEmpty) {
      throw ArgumentError('Configuration error: apiBaseUrl cannot be empty.');
    }

    final parsedUri = Uri.tryParse(config.apiBaseUrl);
    if (parsedUri == null ||
        (parsedUri.scheme != 'http' && parsedUri.scheme != 'https') ||
        parsedUri.host.isEmpty ||
        parsedUri.userInfo.isNotEmpty ||
        parsedUri.hasQuery ||
        parsedUri.hasFragment) {
      throw ArgumentError(
        'Configuration error: apiBaseUrl must be a valid HTTP or HTTPS base URI.',
      );
    }

    if (config.environment.isProduction && parsedUri.scheme != 'https') {
      throw ArgumentError(
        'Configuration error: apiBaseUrl must use HTTPS in production.',
      );
    }

    if (config.connectTimeout.inMilliseconds <= 0) {
      throw ArgumentError(
        'Configuration error: connectTimeout must be greater than zero.',
      );
    }

    if (config.receiveTimeout.inMilliseconds <= 0) {
      throw ArgumentError(
        'Configuration error: receiveTimeout must be greater than zero.',
      );
    }
  }
}
