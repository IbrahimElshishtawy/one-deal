import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/config/app_config.dart';
import 'package:market_space/core/config/config_validator.dart';
import 'package:market_space/core/config/environment.dart';

void main() {
  group('ConfigValidator', () {
    test('passes for valid development configuration', () {
      final config = AppConfig.development();
      expect(() => ConfigValidator.validate(config), returnsNormally);
    });

    test('throws ArgumentError when apiBaseUrl is empty', () {
      const config = AppConfig(
        environment: AppEnvironment.development,
        apiBaseUrl: '',
        connectTimeout: Duration(seconds: 10),
        receiveTimeout: Duration(seconds: 10),
        enableLogging: true,
        enableMockMode: true,
      );
      expect(() => ConfigValidator.validate(config), throwsArgumentError);
    });

    test('throws ArgumentError when apiBaseUrl is malformed', () {
      const config = AppConfig(
        environment: AppEnvironment.development,
        apiBaseUrl: 'not_a_valid_url',
        connectTimeout: Duration(seconds: 10),
        receiveTimeout: Duration(seconds: 10),
        enableLogging: true,
        enableMockMode: true,
      );
      expect(() => ConfigValidator.validate(config), throwsArgumentError);
    });

    test('rejects non-HTTPS production API URLs', () {
      const config = AppConfig(
        environment: AppEnvironment.production,
        apiBaseUrl: 'http://api.example.com/api/v1',
        connectTimeout: Duration(seconds: 10),
        receiveTimeout: Duration(seconds: 10),
        enableLogging: false,
        enableMockMode: false,
      );

      expect(() => ConfigValidator.validate(config), throwsArgumentError);
    });

    test('rejects API URLs containing credentials or query parameters', () {
      for (final apiBaseUrl in [
        'https://user:password@api.example.com/api/v1',
        'https://api.example.com/api/v1?token=secret',
      ]) {
        final config = AppConfig(
          environment: AppEnvironment.development,
          apiBaseUrl: apiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          enableLogging: true,
          enableMockMode: false,
        );

        expect(() => ConfigValidator.validate(config), throwsArgumentError);
      }
    });

    test('throws ArgumentError when timeout is zero or negative', () {
      const config = AppConfig(
        environment: AppEnvironment.development,
        apiBaseUrl: 'https://api.marketspace.eg',
        connectTimeout: Duration.zero,
        receiveTimeout: Duration(seconds: 10),
        enableLogging: true,
        enableMockMode: true,
      );
      expect(() => ConfigValidator.validate(config), throwsArgumentError);
    });
  });
}
